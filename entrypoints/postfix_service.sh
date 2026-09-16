#!/bin/bash
# Postfix service entrypoint (includes mlmmj/mlmmjadmin).

. /docker/functions.sh

POSTFIX_CONF_MAIN_CF="/etc/postfix/main.cf"
POSTFIX_CONF_MASTER_CF="/etc/postfix/master.cf"
POSTFIX_USERDB_LOOKUP_CONF_DIR="/etc/postfix/mysql"
POSTFIX_SPOOL_DIR="/var/spool/postfix"
POSTFIX_CUSTOM_CONF_DIR="/opt/iredmail/custom/postfix"
POSTFIX_CUSTOM_CONF_MAIN_CF="/opt/iredmail/custom/postfix/main.cf"
POSTFIX_CUSTOM_CONF_MASTER_CF="/opt/iredmail/custom/postfix/master.cf"

SSL_DHPARAM512_FILE='/opt/iredmail/ssl/dhparam512.pem'
SSL_DHPARAM2048_FILE='/opt/iredmail/ssl/dhparam2048.pem'

require_non_empty_var HOSTNAME ${HOSTNAME}
require_non_empty_var FIRST_MAIL_DOMAIN ${FIRST_MAIL_DOMAIN}
require_non_empty_var VMAIL_DB_PASSWORD ${VMAIL_DB_PASSWORD}
require_non_empty_var VMAIL_DB_ADMIN_PASSWORD ${VMAIL_DB_ADMIN_PASSWORD}

# Wait for dependencies.
wait_for_service "${SQL_SERVER_ADDRESS:-mariadb}" "${SQL_SERVER_PORT:-3306}" 60
wait_for_service dovecot 12346 60

# Update message size limit.
_size="$((MESSAGE_SIZE_LIMIT_IN_MB * 1024 * 1024))"
${CMD_SED} "s#^mailbox_size_limit.*#mailbox_size_limit = ${_size}#g" ${POSTFIX_CONF_MAIN_CF}
${CMD_SED} "s#^message_size_limit.*#message_size_limit = ${_size}#g" ${POSTFIX_CONF_MAIN_CF}

# Disable iRedAPD if not enabled.
if [[ X"${USE_IREDAPD}" == X'NO' ]]; then
    ${CMD_SED} 's#check_policy_service inet:127.0.0.1:7777##' ${POSTFIX_CONF_MAIN_CF}
fi

if [[ X"${USE_IREDAPD}" == X'NO' ]] || [[ X"${POSTFIX_ENABLE_SRS}" == X'NO' ]]; then
    ${CMD_SED} 's#tcp:127.0.0.1:7778##g' ${POSTFIX_CONF_MAIN_CF}
    ${CMD_SED} 's#tcp:127.0.0.1:7779##g' ${POSTFIX_CONF_MAIN_CF}
fi

if [[ X"${USE_ANTISPAM}" != X'YES' ]]; then
    ${CMD_SED} 's#smtp-amavis:\[127.0.0.1\]:10024##g' ${POSTFIX_CONF_MAIN_CF}
    ${CMD_SED} 's#    -o content_filter=smtp-amavis:\[127.0.0.1\]:10026##g' ${POSTFIX_CONF_MASTER_CF}
fi

chown root:postfix ${POSTFIX_USERDB_LOOKUP_CONF_DIR}/*.cf

install -d -o root -g root -m 0755 ${POSTFIX_CUSTOM_CONF_DIR}
install -d -o root -g root -m 0755 /opt/iredmail/custom/postfix/disclaimer

# Create default disclaimer files.
touch /opt/iredmail/custom/postfix/disclaimer/default.txt
touch /opt/iredmail/custom/postfix/disclaimer/default.html

# Create aliases.
for u in amavis clamav dovecot iredadmin iredapd mlmmj mysql nginx postfix vmail; do
    if ! grep "^${u}:" /etc/postfix/aliases &>/dev/null; then
        echo "${u}: root" >> /etc/postfix/aliases
    fi
done

# Create placeholder custom postfix files if missing (referenced in main.cf).
for f in /opt/iredmail/custom/postfix/postscreen_access.cidr \
         /opt/iredmail/custom/postfix/smtp_tls_policy \
         /opt/iredmail/custom/postfix/header_checks.pcre \
         /opt/iredmail/custom/postfix/body_checks.pcre \
         /opt/iredmail/custom/postfix/rdns_access.pcre \
         /opt/iredmail/custom/postfix/helo_access.pcre \
         /opt/iredmail/custom/postfix/sender_access.pcre \
         /opt/iredmail/custom/postfix/recipient_access.pcre \
         /opt/iredmail/custom/postfix/transport \
         /opt/iredmail/custom/postfix/sender_bcc \
         /opt/iredmail/custom/postfix/recipient_bcc; do
    [[ -f ${f} ]] || touch ${f}
done

${CMD_SED} 's#^root:.*##g' /etc/postfix/aliases
echo "root: ${POSTMASTER_EMAIL:-postmaster@${FIRST_MAIL_DOMAIN}}" >> /etc/postfix/aliases
postalias /etc/postfix/aliases
postalias /opt/iredmail/custom/postfix/aliases

for f in /etc/postfix/transport /etc/postfix/smtp_tls_policy \
    /opt/iredmail/custom/postfix/transport /opt/iredmail/custom/postfix/smtp_tls_policy \
    /opt/iredmail/custom/postfix/sender_bcc /opt/iredmail/custom/postfix/recipient_bcc; do
    postmap hash:${f}
    chown root:postfix ${f}.db
    chmod 0640 ${f}.db
done

# Copy resolv.conf and hosts to postfix chroot.
install -d -o root -g postfix -m 0770 ${POSTFIX_SPOOL_DIR}/etc
for f in localtime hosts resolv.conf; do
    if [[ -f /etc/${f} ]]; then
        cp -f /etc/${f} ${POSTFIX_SPOOL_DIR}/etc/
        chown postfix:root ${POSTFIX_SPOOL_DIR}/etc/${f}
        chmod 0755 ${POSTFIX_SPOOL_DIR}/etc/${f}
    fi
done

# Generate DH params if missing.
if [[ ! -f ${SSL_DHPARAM512_FILE} ]]; then
    openssl dhparam -out ${SSL_DHPARAM512_FILE} 512 >/dev/null
fi
if [[ ! -f ${SSL_DHPARAM2048_FILE} ]]; then
    LOG "Generating dh param file: ${SSL_DHPARAM2048_FILE}."
    openssl dhparam -out ${SSL_DHPARAM2048_FILE} 2048 >/dev/null
fi
chmod 0644 ${SSL_DHPARAM512_FILE} ${SSL_DHPARAM2048_FILE}

# Create log file.
create_log_file /var/log/mail.log

# Update SQL parameters in lookup configs.
${CMD_SED} "s#PH_HOSTNAME#${HOSTNAME}#g" ${POSTFIX_CONF_MAIN_CF}
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${POSTFIX_USERDB_LOOKUP_CONF_DIR}/*.cf
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${POSTFIX_USERDB_LOOKUP_CONF_DIR}/*.cf
${CMD_SED} "s#PH_VMAIL_DB_PASSWORD#${VMAIL_DB_PASSWORD}#g" ${POSTFIX_USERDB_LOOKUP_CONF_DIR}/*.cf

# Use custom main.cf/master.cf
if [ -f ${POSTFIX_CUSTOM_CONF_MAIN_CF} ]; then
    LOG "Using custom main.cf."
    mv ${POSTFIX_CONF_MAIN_CF}{,.bak}
    ln -sf ${POSTFIX_CUSTOM_CONF_MAIN_CF} ${POSTFIX_CONF_MAIN_CF}
fi
if [ -f ${POSTFIX_CUSTOM_CONF_MASTER_CF} ]; then
    LOG "Using custom master.cf."
    mv ${POSTFIX_CONF_MASTER_CF}{,.bak}
    ln -sf ${POSTFIX_CUSTOM_CONF_MASTER_CF} ${POSTFIX_CONF_MASTER_CF}
fi

# Set hostname.
echo "${HOSTNAME}" > /etc/mailname

# Create mlmmj directories.
for d in /var/vmail/mlmmj /var/vmail/mlmmj-archive; do
    [[ -d ${d} ]] || mkdir -p ${d}
    chown mlmmj:mlmmj ${d}
done

# Update mlmmjadmin settings.
MLMMJADMIN_CONF="/opt/mlmmjadmin/settings.py"
MLMMJADMIN_CUSTOM_CONF="/opt/iredmail/custom/mlmmjadmin/settings.py"
[[ -d /opt/iredmail/custom/mlmmjadmin ]] || mkdir -p /opt/iredmail/custom/mlmmjadmin
[[ -f ${MLMMJADMIN_CUSTOM_CONF} ]] || touch ${MLMMJADMIN_CUSTOM_CONF}
ln -sf ${MLMMJADMIN_CUSTOM_CONF} /opt/mlmmjadmin/custom_settings.py

update_py_conf ${MLMMJADMIN_CONF} db_host "${SQL_SERVER_ADDRESS:-mariadb}"
update_py_conf ${MLMMJADMIN_CONF} db_port "${SQL_SERVER_PORT:-3306}" int
update_py_conf ${MLMMJADMIN_CONF} db_password "${VMAIL_DB_PASSWORD}"
update_py_conf ${MLMMJADMIN_CONF} api_token "${MLMMJADMIN_API_TOKEN}"

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting Postfix."
exec postfix start-fg

#!/bin/bash
# Dovecot service entrypoint.

. /docker/functions.sh

DOVECOT_CONF="/etc/dovecot/dovecot.conf"
DOVECOT_USERDB_CONF="/etc/dovecot/dovecot-mysql.conf"
SSL_CERT_DIR='/opt/iredmail/ssl'
SSL_CERT_FILE='/opt/iredmail/ssl/cert.pem'
SSL_KEY_FILE='/opt/iredmail/ssl/key.pem'
SSL_COMBINED_FILE='/opt/iredmail/ssl/combined.pem'
SSL_DHPARAM2048_FILE='/opt/iredmail/ssl/dhparam2048.pem'

POSTMASTER_EMAIL="${POSTMASTER_EMAIL:=postmaster@${FIRST_MAIL_DOMAIN}}"

require_non_empty_var HOSTNAME ${HOSTNAME}
require_non_empty_var FIRST_MAIL_DOMAIN ${FIRST_MAIL_DOMAIN}
require_non_empty_var VMAIL_DB_PASSWORD ${VMAIL_DB_PASSWORD}
require_non_empty_var VMAIL_DB_ADMIN_PASSWORD ${VMAIL_DB_ADMIN_PASSWORD}

# Create required directories.
for d in /var/vmail/vmail1 ${SSL_CERT_DIR} /etc/dovecot/conf-enabled; do
    [[ -d ${d} ]] || mkdir -p ${d}
done

# Create self-signed ssl cert.
if [[ ! -f ${SSL_CERT_FILE} ]] || [[ ! -f ${SSL_KEY_FILE} ]]; then
    LOG "Generating self-signed ssl cert under ${SSL_CERT_DIR}."
    openssl req -x509 -nodes -sha256 -days 3650 \
        -subj "/C=SI/ST=Domzale/L=Domzale/O=IT/CN=${HOSTNAME}/emailAddress=${POSTMASTER_EMAIL}" \
        -newkey rsa:4096 \
        -out ${SSL_CERT_FILE} \
        -keyout ${SSL_KEY_FILE} >/dev/null
    cp -f ${SSL_CERT_FILE} ${SSL_COMBINED_FILE}
fi
chmod 0644 ${SSL_CERT_FILE} ${SSL_KEY_FILE} ${SSL_COMBINED_FILE}

# Create dh param.
if [[ ! -f ${SSL_DHPARAM2048_FILE} ]]; then
    LOG "Generating dh param file: ${SSL_DHPARAM2048_FILE}."
    openssl dhparam -out ${SSL_DHPARAM2048_FILE} 2048 >/dev/null
fi
chmod 0644 ${SSL_DHPARAM2048_FILE}

# Set mailbox permissions.
chown vmail:vmail /var/vmail/vmail1
chmod 0700 /var/vmail/vmail1

# Enable modular config files.
for f in service-imap-hibernate.conf stats.conf; do
    ln -sf /etc/dovecot/conf-available/${f} /etc/dovecot/conf-enabled/${f}
done

# Set permissions.
touch_files root root 0644 ${DOVECOT_CONF}
touch_files dovecot dovecot 0640 \
    ${DOVECOT_USERDB_CONF} \
    /etc/dovecot/dovecot-used-quota.conf \
    /etc/dovecot/dovecot-last-login.conf \
    /etc/dovecot/dovecot-share-folder.conf \
    /etc/dovecot/dovecot-master-users

# Update SQL parameters.
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${DOVECOT_USERDB_CONF} /etc/dovecot/*.conf
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${DOVECOT_USERDB_CONF} /etc/dovecot/*.conf
${CMD_SED} "s#PH_HOSTNAME#${HOSTNAME}#g" ${DOVECOT_USERDB_CONF} /etc/dovecot/*.conf
${CMD_SED} "s#\(.*user=vmail password=\).*#\1${VMAIL_DB_PASSWORD}#g" ${DOVECOT_USERDB_CONF}
${CMD_SED} "s#\(.*user=vmailadmin password=\).*#\1${VMAIL_DB_ADMIN_PASSWORD}#g" ${DOVECOT_USERDB_CONF} /etc/dovecot/*.conf

# Set hostname in /etc/mailname.
echo "${HOSTNAME}" > /etc/mailname

# Create required run directories.
install -d -o dovecot -g dovecot -m 0755 /run/dovecot

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting Dovecot."
exec dovecot -F -c ${DOVECOT_CONF}

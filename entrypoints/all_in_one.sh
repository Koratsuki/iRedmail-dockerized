#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>
#
# This file is managed by iRedMail Team <support@iredmail.org> with Ansible,
# please do __NOT__ modify it manually.
#
ENTRYPOINTS_DIR="/docker/entrypoints"
SETTINGS_CONF="${ENTRYPOINTS_DIR}/settings.conf"
. ${ENTRYPOINTS_DIR}/functions.sh
# Store env in a temporary file for further reading.
tmp_env_file='/tmp/env'
env > ${tmp_env_file}
. ${SETTINGS_CONF}
params="$(grep '^[0-9a-zA-Z]' ${SETTINGS_CONF} | awk -F'=' '{print $1}')"
# Set random passwords.
for param in ${params}; do
    if echo ${param} | grep -E '(_DB_PASSWORD|^MLMMJADMIN_API_TOKEN|^IREDAPD_SRS_SECRET|^ROUNDCUBE_DES_KEY|^MYSQL_ROOT_PASSWORD|^VMAIL_DB_ADMIN_PASSWORD)$' &>/dev/null; then
        if grep "^${param}=" ${SETTINGS_CONF} &>/dev/null; then
            # Replace existing variable to avoid duplicate lines.
            ${CMD_SED} "s#^\(${param}=\).*#\1$(${RANDOM_PASSWORD})#g" ${SETTINGS_CONF}
        else
            echo "${param}=$(${RANDOM_PASSWORD})" >> ${SETTINGS_CONF}
        fi
    fi
done
# If parameter is defined as environment variables, replace it in config file.
for param in ${params}; do
    _env_line="$(grep "^${param}=" ${tmp_env_file})"
    _env_value="${_env_line#*=}"
    if [ X"${_env_value}" != X'' ]; then
        # Replace in place instead of appending it.
        ${CMD_SED} "s#^${param}=.*#${param}=${_env_value}#g" ${SETTINGS_CONF}
    fi
done
rm -f ${tmp_env_file}
# It now contains both default and custom settings.
. ${SETTINGS_CONF}
# Make sure config file is not world-readable.
chown root ${SETTINGS_CONF}
chmod 0400 ${SETTINGS_CONF}
# Check required variables.
require_non_empty_var HOSTNAME ${HOSTNAME}
check_fqdn_hostname ${HOSTNAME}
require_non_empty_var FIRST_MAIL_DOMAIN ${FIRST_MAIL_DOMAIN}
require_non_empty_var FIRST_MAIL_DOMAIN_ADMIN_PASSWORD ${FIRST_MAIL_DOMAIN_ADMIN_PASSWORD}
install -d -m 0755 /var/run/supervisord /var/log/supervisor
LOG "Remove leftover pid files which may cause service fail to start."
find /run -name "*.pid" | xargs rm -f {}
# Store FQDN in /etc/mailname.
# FYI: https://wiki.debian.org/EtcMailName
echo "${HOSTNAME}" > /etc/mailname
run_entrypoint ${ENTRYPOINTS_DIR}/rsyslog.sh
run_entrypoint ${ENTRYPOINTS_DIR}/cron.sh
SUP_SERVICES="cron rsyslog dovecot postfix mlmmjadmin"

if [ -n "$SQL_SERVER_ADDRESS" ]; then
    echo "SQL_SERVER_ADDRESS is defined (${SQL_SERVER_ADDRESS}), skiping mariadb.sh..."
else
    run_entrypoint "${ENTRYPOINTS_DIR}/mariadb.sh"
    SUP_SERVICES="${SUP_SERVICES} mariadb"
fi

run_entrypoint ${ENTRYPOINTS_DIR}/dovecot.sh
run_entrypoint ${ENTRYPOINTS_DIR}/postfix.sh
run_entrypoint ${ENTRYPOINTS_DIR}/mlmmj.sh
run_entrypoint ${ENTRYPOINTS_DIR}/mlmmjadmin.sh
# Update all placeholders in /root/iRedMail/iRedMail.tips.
. ${ENTRYPOINTS_DIR}/tip_file.sh
# Applications controlled by supervisor.
# Program name must be the name of modular config files without '.conf'.
if [[ X"${USE_IREDAPD}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/iredapd.sh
    SUP_SERVICES="${SUP_SERVICES} iredapd"
fi
# Nginx & php-fpm
if [[ X"${USE_ROUNDCUBE}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/nginx.sh
    run_entrypoint ${ENTRYPOINTS_DIR}/phpfpm.sh
fi
# SOGo runs in a separate external container; symlink its nginx reverse-proxy template.
if [[ X"${USE_SOGO}" == X'YES' ]]; then
    gen_symlink_of_nginx_tmpl default-ssl sogo 90-sogo
fi
if [[ X"${USE_ROUNDCUBE}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/roundcube.sh
    SUP_SERVICES="${SUP_SERVICES} nginx phpfpm"
fi
if [[ X"${USE_FAIL2BAN}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/fail2ban.sh
    SUP_SERVICES="${SUP_SERVICES} fail2ban"
fi
if [[ X"${USE_IREDADMIN}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/iredadmin.sh
    SUP_SERVICES="${SUP_SERVICES} iredadmin"
fi

if [ -z "$CLAMAV_HOST" ] && [ "$USE_ANTISPAM" = 'YES' ]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/clamav.sh
    SUP_SERVICES="${SUP_SERVICES} clamav"
fi

if [[ X"${USE_ANTISPAM}" == X'YES' ]]; then
    run_entrypoint ${ENTRYPOINTS_DIR}/antispam.sh
    SUP_SERVICES="${SUP_SERVICES} amavisd"
fi


for srv in ${SUP_SERVICES}; do
    ln -sf /etc/supervisor/conf-available/${srv}.conf /etc/supervisor/conf.d/${srv}.conf
done
# Run specified commands in Dockerfile `CMD`.
LOG "CMD: $@"
exec "$@"

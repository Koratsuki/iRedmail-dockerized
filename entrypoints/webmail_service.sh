#!/bin/bash
# Webmail service entrypoint (Nginx + PHP-FPM + Roundcube + iRedAdmin).

. /docker/functions.sh

ROUNDCUBE_CONF="/opt/www/roundcubemail/config/config.inc.php"
ROUNDCUBE_DOCUMENT_ROOT_SYMLINK="/opt/www/roundcubemail"
IREDADMIN_CONF="/opt/www/iredadmin/settings.py"
IREDADMIN_CUSTOM_CONF="/opt/iredmail/custom/iredadmin/settings.py"

require_non_empty_var HOSTNAME ${HOSTNAME}
require_non_empty_var FIRST_MAIL_DOMAIN ${FIRST_MAIL_DOMAIN}
require_non_empty_var ROUNDCUBE_DB_PASSWORD ${ROUNDCUBE_DB_PASSWORD}
require_non_empty_var ROUNDCUBE_DES_KEY ${ROUNDCUBE_DES_KEY}
require_non_empty_var IREDADMIN_DB_PASSWORD ${IREDADMIN_DB_PASSWORD}
require_non_empty_var VMAIL_DB_ADMIN_PASSWORD ${VMAIL_DB_ADMIN_PASSWORD}

# Wait for MariaDB.
wait_for_service "${SQL_SERVER_ADDRESS:-mariadb}" "${SQL_SERVER_PORT:-3306}" 60

# --- Roundcube Setup ---
ROUNDCUBE_CUSTOM_CONF_DIR="/opt/iredmail/custom/roundcube"
for dir in ${ROUNDCUBE_CUSTOM_CONF_DIR} \
    ${ROUNDCUBE_CUSTOM_CONF_DIR}/plugins \
    ${ROUNDCUBE_CUSTOM_CONF_DIR}/skins \
    ${ROUNDCUBE_CUSTOM_CONF_DIR}/images; do
    [[ -d ${dir} ]] || mkdir -p ${dir}
    chmod 0755 ${dir}
done

# Create custom config files.
for conf_name in custom.inc.php config_managesieve.inc.php config_markasjunk.inc.php config_password.inc.php; do
    _conf="${ROUNDCUBE_CUSTOM_CONF_DIR}/${conf_name}"
    if [ ! -f ${_conf} ]; then
        touch ${_conf}
        echo '<?php' >> ${_conf}
    fi
done

touch_files www-data www-data 0440 \
    ${ROUNDCUBE_CONF} \
    ${ROUNDCUBE_CUSTOM_CONF_DIR}/*.inc.php \
    /opt/www/roundcubemail/plugins/managesieve/config.inc.php \
    /opt/www/roundcubemail/plugins/password/config.inc.php \
    /opt/www/roundcubemail/plugins/markasjunk/config.inc.php

# Update Roundcube SQL settings.
update_rc_setting() {
    _var="$1"
    _value="$2"
    _type="$3"
    if [ X"${_type}" == X'bool' ]; then
        ${CMD_SED} "s#^\(.config..${_var}.. =\).*#\1 ${_value};#g" ${ROUNDCUBE_CONF}
    else
        ${CMD_SED} "s#^\(.config..${_var}.. =\).*#\1 '${_value}';#g" ${ROUNDCUBE_CONF}
    fi
}

update_rc_setting db_dsnw "mysqli://roundcube:${ROUNDCUBE_DB_PASSWORD}@${SQL_SERVER_ADDRESS:-mariadb}:${SQL_SERVER_PORT:-3306}/roundcubemail"
update_rc_setting des_key "${ROUNDCUBE_DES_KEY}"
update_rc_setting max_message_size "${MESSAGE_SIZE_LIMIT_IN_MB}M"
update_rc_setting imap_host "ssl://dovecot:993"
update_rc_setting smtp_host "ssl://postfix:465"

# Update password plugin placeholders.
cd ${ROUNDCUBE_DOCUMENT_ROOT_SYMLINK}/plugins/password/
${CMD_SED} "s#PH_ROUNDCUBE_DB_PASSWORD#${ROUNDCUBE_DB_PASSWORD}#g" config.inc.php
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" config.inc.php
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" config.inc.php

# Create log directory.
create_log_dir /var/log/roundcube
create_log_file /var/log/roundcube/roundcube.log

# --- iRedAdmin Setup ---
[[ -d /opt/iredmail/custom/iredadmin ]] || mkdir -p /opt/iredmail/custom/iredadmin
[[ -f ${IREDADMIN_CUSTOM_CONF} ]] || touch ${IREDADMIN_CUSTOM_CONF}
ln -sf ${IREDADMIN_CUSTOM_CONF} /opt/www/iredadmin/custom_settings.py
chown iredadmin:iredadmin ${IREDADMIN_CONF} ${IREDADMIN_CUSTOM_CONF}
chmod 0400 ${IREDADMIN_CONF} ${IREDADMIN_CUSTOM_CONF}

create_log_dir /var/log/iredadmin
create_log_file /var/log/iredadmin/iredadmin.log

# Update iRedAdmin SQL settings.
${CMD_SED} "s#PH_FIRST_MAIL_DOMAIN#${FIRST_MAIL_DOMAIN}#g" ${IREDADMIN_CONF}
${CMD_SED} "s#PH_HOSTNAME#${HOSTNAME}#g" ${IREDADMIN_CONF}
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${IREDADMIN_CONF}
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${IREDADMIN_CONF}

update_py_conf ${IREDADMIN_CONF} vmail_db_password "${VMAIL_DB_ADMIN_PASSWORD}"
update_py_conf ${IREDADMIN_CONF} iredadmin_db_password "${IREDADMIN_DB_PASSWORD}"
update_py_conf ${IREDADMIN_CONF} mlmmjadmin_api_token "${MLMMJADMIN_API_TOKEN}"

if [[ X"${USE_ANTISPAM}" == X'YES' ]]; then
    update_py_conf ${IREDADMIN_CONF} amavisd_db_password "${AMAVISD_DB_PASSWORD}"
else
    update_py_conf ${IREDADMIN_CONF} amavisd_enable_logging False bool
    update_py_conf ${IREDADMIN_CONF} amavisd_enable_quarantine False bool
    update_py_conf ${IREDADMIN_CONF} amavisd_enable_policy_lookup False bool
fi

if [[ X"${USE_IREDAPD}" != X'YES' ]]; then
    update_py_conf ${IREDADMIN_CONF} iredapd_enabled False bool
fi

if [[ X"${FAIL2BAN_STORE_BANNED_IP_IN_DB}" != X'YES' ]]; then
    update_py_conf ${IREDADMIN_CONF} fail2ban_enabled False bool
fi

# --- Nginx Setup ---
# Enable default sites.
[[ -d /etc/nginx/sites-enabled ]] || mkdir -p /etc/nginx/sites-enabled
[[ -d /etc/nginx/conf-enabled ]] || mkdir -p /etc/nginx/conf-enabled

for site in 00-default.conf 00-default-ssl.conf; do
    src="/etc/nginx/sites-available/${site}"
    [[ -e ${src} ]] && ln -sf ${src} /etc/nginx/sites-enabled/${site}
done

for conf in /etc/nginx/conf-available/*.conf; do
    f="$(basename ${conf})"
    ln -sf /etc/nginx/conf-available/${f} /etc/nginx/conf-enabled/${f}
done

# --- PHP-FPM Setup ---
# Ensure PHP-FPM run directory exists.
install -d -m 0755 /run/php

# Ensure PHP-FPM log directory exists.
install -d -o www-data -g www-data -m 0755 /var/log/php-fpm

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

# Start PHP-FPM in background.
LOG "Starting PHP-FPM."
php-fpm8.3 --nodaemonize &

# Start uwsgi for iRedAdmin in background.
LOG "Starting uwsgi for iRedAdmin."
install -d -o iredadmin -g iredadmin -m 0755 /var/log/iredadmin
uwsgi --plugin python3 --socket 127.0.0.1:7791 --module iredadmin:application --processes 4 --master --uid iredadmin --gid iredadmin --chdir /opt/www/iredadmin --daemonize /var/log/iredadmin/uwsgi.log

# Start Nginx in foreground.
LOG "Starting Nginx."
exec nginx -c /etc/nginx/nginx.conf -g 'daemon off;'

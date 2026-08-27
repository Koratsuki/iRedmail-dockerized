#!/bin/bash
# iRedAPD service entrypoint.

. /docker/functions.sh

IREDAPD_CONF="/opt/iRedAPD-6.2/settings.py"
IREDAPD_CUSTOM_CONF="/opt/iredmail/custom/iredapd/settings.py"
IREDAPD_LOG_DIR="/var/log/iredapd"

require_non_empty_var HOSTNAME ${HOSTNAME}
require_non_empty_var IREDAPD_DB_PASSWORD ${IREDAPD_DB_PASSWORD}
require_non_empty_var VMAIL_DB_PASSWORD ${VMAIL_DB_PASSWORD}
require_non_empty_var AMAVISD_DB_PASSWORD ${AMAVISD_DB_PASSWORD}

# Wait for MariaDB.
wait_for_service "${SQL_SERVER_ADDRESS:-mariadb}" "${SQL_SERVER_PORT:-3306}" 60

# Create required directories.
[[ -d /opt/iredmail/custom/iredapd ]] || mkdir -p /opt/iredmail/custom/iredapd
[[ -f ${IREDAPD_CUSTOM_CONF} ]] || touch ${IREDAPD_CUSTOM_CONF}
ln -sf ${IREDAPD_CUSTOM_CONF} /opt/iRedAPD-6.2/custom_settings.py

create_log_dir ${IREDAPD_LOG_DIR}
create_log_file ${IREDAPD_LOG_DIR}/iredapd.log

# Update parameters.
${CMD_SED} "s#PH_HOSTNAME#${HOSTNAME}#g" ${IREDAPD_CONF}
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${IREDAPD_CONF}
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${IREDAPD_CONF}

update_py_conf ${IREDAPD_CONF} vmail_db_password "${VMAIL_DB_PASSWORD}"
update_py_conf ${IREDAPD_CONF} amavisd_db_password "${AMAVISD_DB_PASSWORD}"
update_py_conf ${IREDAPD_CONF} iredapd_db_password "${IREDAPD_DB_PASSWORD}"

if [[ X"${IREDAPD_SRS_SECRET}" != X'' ]]; then
    ${CMD_SED} "s#PH_IREDAPD_SRS_SECRET#${IREDAPD_SRS_SECRET}#g" ${IREDAPD_CONF}
fi

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting iRedAPD."
exec python3 /opt/iRedAPD-6.2/iredapd.py --foreground

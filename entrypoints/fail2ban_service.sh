#!/bin/bash
# Fail2ban service entrypoint.

. /docker/functions.sh

require_non_empty_var FAIL2BAN_DB_PASSWORD ${FAIL2BAN_DB_PASSWORD}

# Wait for MariaDB.
wait_for_service "${SQL_SERVER_ADDRESS:-mariadb}" "${SQL_SERVER_PORT:-3306}" 60

# Create log directory.
create_log_dir /var/log/fail2ban
create_log_file /var/log/fail2ban/fail2ban.log

# Update SQL settings in fail2ban config.
F2B_LOCAL="/etc/fail2ban/fail2ban.local"
if [[ -f ${F2B_LOCAL} ]]; then
    ${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${F2B_LOCAL}
    ${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${F2B_LOCAL}
    ${CMD_SED} "s#PH_FAIL2BAN_DB_PASSWORD#${FAIL2BAN_DB_PASSWORD}#g" ${F2B_LOCAL}
fi

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting Fail2ban."
exec fail2ban-server -f -x -v start

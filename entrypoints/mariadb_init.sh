#!/bin/bash
# MariaDB initialization entrypoint.
# Runs once to create databases, users, and schemas.

. /docker/functions.sh

SETTINGS_CONF="/docker/entrypoints/settings.conf"
DATA_DIR="/var/lib/mysql"
SOCKET_PATH="/run/mysqld/mysqld.sock"
CUSTOM_CONF_DIR="/opt/iredmail/custom/mysql"
DOT_MY_CNF="/root/.my.cnf"
PRE_START_SCRIPTS_DIR="/docker/mariadb/pre_start"

require_non_empty_var MYSQL_ROOT_PASSWORD ${MYSQL_ROOT_PASSWORD}
require_non_empty_var VMAIL_DB_PASSWORD ${VMAIL_DB_PASSWORD}
require_non_empty_var VMAIL_DB_ADMIN_PASSWORD ${VMAIL_DB_ADMIN_PASSWORD}

[[ -d ${CUSTOM_CONF_DIR} ]] || mkdir -p ${CUSTOM_CONF_DIR}
# Create required directories.
install -d -o mysql -g mysql -m 0755 "$(dirname ${SOCKET_PATH})"
[[ -d ${DATA_DIR} ]] || mkdir -p ${DATA_DIR}

_first_run="NO"
if [[ ! -d "${DATA_DIR}/mysql" ]]; then
    _first_run="YES"
fi

# If the database is already initialized, skip entirely. Re-running the
# temporary instance and pre_start scripts here is unnecessary and fragile
# (the scripts reference files owned by other containers), so exit cleanly.
if [[ X"${_first_run}" != X"YES" ]]; then
    LOG "MariaDB data already initialized; skipping initialization."
    exit 0
fi

cmd_mysql_opts="--protocol=socket -uroot -hlocalhost --socket=${SOCKET_PATH}"
cmd_mysql="mysql ${cmd_mysql_opts}"

cmd_mysqld_opts="--bind-address=127.0.0.1 --datadir=${DATA_DIR} --socket=${SOCKET_PATH}"
if [[ X"${_first_run}" != X'YES' ]]; then
    cmd_mysqld_opts="${cmd_mysqld_opts} --skip-grant-tables"
fi

start_temp_mysql_instance() {
    LOG "Starting temporary MariaDB instance."
    mysqld ${cmd_mysqld_opts} &
    _pid="$!"
    echo "${_pid}" > /tmp/temp_instance_pid

    for i in $(seq 30); do
        if mysqladmin --socket="${SOCKET_PATH}" ping &>/dev/null; then
            break
        fi
        sleep 1
        if [[ "$i" == "30" ]]; then
            LOG_ERROR "Initialization failed. Check ${DATA_DIR}/mysqld.err"
            exit 255
        fi
    done
}

stop_temp_mysql_instance() {
    LOG "Stopping temporary mysql instance."
    _pid="$(cat /tmp/temp_instance_pid)"
    if ! kill -s TERM "${_pid}" || ! wait "${_pid}"; then
        LOG_ERROR "Failed to stop temporary MariaDB instance."
        exit 255
    fi
    rm -f /tmp/temp_instance_pid
}

create_root_user() {
    _file="$(mktemp -u)"
    cat <<-EOF > ${_file}
SET @@SESSION.SQL_LOG_BIN=0;
SET PASSWORD FOR 'root'@'localhost'=PASSWORD('${MYSQL_ROOT_PASSWORD}');
GRANT ALL ON *.* TO 'root'@'localhost' WITH GRANT OPTION;
CREATE USER 'root'@'%' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
GRANT ALL ON *.* TO 'root'@'%' WITH GRANT OPTION;
DELETE from mysql.user WHERE User='';
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
EOF
    LOG "Create MariaDB root user."
    sh -c "${cmd_mysql} < ${_file}"
    rm -f ${_file}
}

create_dot_my_cnf() {
    cat <<EOF > ${DOT_MY_CNF}
[client]
host=localhost
user=root
password="${MYSQL_ROOT_PASSWORD}"
socket="${SOCKET_PATH}"
EOF
}

run_scripts_in_dir() {
    _dir="${1}"
    if [[ -f ${DOT_MY_CNF} ]]; then
        _cmd_mysql="mysql --defaults-file=${DOT_MY_CNF} ${cmd_mysql_opts}"
    else
        _cmd_mysql="${cmd_mysql}"
    fi

    if [[ -d ${_dir} ]] && [[ "$(ls -A ${_dir})" ]]; then
        for f in ${_dir}/*; do
            case "$f" in
                *.sh)
                    LOG "[Run] $f"
                    . "$f"
                    ;;
                *.sql)
                    LOG "[Run] $f"
                    sh -c "${_cmd_mysql}" < "$f"
                    ;;
                *.mysql) : ;;
                *) LOG "[Ignore] $f" ;;
            esac
        done
    fi
}

# Initialize database
if [[ X"${_first_run}" == X'YES' ]]; then
    LOG "Initializing database ..."
    mysql_install_db --user=mysql --datadir=${DATA_DIR} >/dev/null
fi

start_temp_mysql_instance

[[ X"${_first_run}" == X"YES" ]] && create_root_user
[[ X"${_first_run}" != X"YES" ]] && mysql -u root --socket=${SOCKET_PATH} -e "FLUSH PRIVILEGES; ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}'; FLUSH PRIVILEGES;"

create_dot_my_cnf

# Only execute the pre_start scripts (schema/users) on a fresh first run.
# On subsequent runs the databases are already initialized; re-running the
# scripts here would fail because they reference files owned by other
# containers (e.g. /opt/iredapd, /opt/www/roundcubemail) that are not
# present in this split-container MariaDB image.
if [[ X"${_first_run}" == X"YES" ]] && [[ -d ${PRE_START_SCRIPTS_DIR} ]] && [[ "$(ls -A ${PRE_START_SCRIPTS_DIR})" ]]; then
    run_scripts_in_dir ${PRE_START_SCRIPTS_DIR}
fi

stop_temp_mysql_instance

LOG "MariaDB initialization complete."

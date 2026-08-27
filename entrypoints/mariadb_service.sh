#!/bin/bash
# MariaDB service entrypoint.
# Starts mysqld directly (init is done by mariadb_init.sh as a one-shot job).

. /docker/functions.sh

DATA_DIR="/var/lib/mysql"
SOCKET_PATH="/run/mysqld/mysqld.sock"
CUSTOM_CONF_DIR="/opt/iredmail/custom/mysql"

[[ -d ${CUSTOM_CONF_DIR} ]] || mkdir -p ${CUSTOM_CONF_DIR}
# Create required directories.
install -d -o mysql -g mysql -m 0755 "$(dirname ${SOCKET_PATH})"
[[ -d ${DATA_DIR} ]] || mkdir -p ${DATA_DIR}
chown -R mysql:mysql ${DATA_DIR}

LOG "Starting MariaDB daemon."
exec mysqld --user=mysql --datadir=${DATA_DIR} --socket=${SOCKET_PATH} --bind-address=0.0.0.0

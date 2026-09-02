#!/bin/bash

require_non_empty_var SOGO_DB_PASSWORD ${SOGO_DB_PASSWORD}

LOG "Create SOGo database user."

mysql ${cmd_mysql_opts} <<EOF
CREATE DATABASE IF NOT EXISTS sogo
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'sogo'@'%'
    IDENTIFIED BY '${SOGO_DB_PASSWORD}';

ALTER USER 'sogo'@'%' IDENTIFIED BY '${SOGO_DB_PASSWORD}';
EOF

LOG "Apply SOGo database privileges."

mysql ${cmd_mysql_opts} sogo < /docker/mariadb/pre_start/sogo.mysql

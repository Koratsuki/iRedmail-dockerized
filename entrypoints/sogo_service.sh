#!/bin/bash
# SOGo service entrypoint.
# Generates /etc/sogo/sogo.conf from the template and starts sogod.

. /docker/functions.sh

SOGO_CONF_TEMPLATE="/etc/sogo/sogo.conf.template"
SOGO_CONF="/etc/sogo/sogo.conf"

# Set defaults for optional variables and export them so that envsubst
# (which only sees the environment) can substitute them in the template.
export SOGO_DB_USER="${SOGO_DB_USER:-sogo}"
export SOGO_DB_HOST="${SOGO_DB_HOST:-mariadb}"
export SOGO_DB_PORT="${SOGO_DB_PORT:-3306}"
export SOGO_IMAP_HOST="${SOGO_IMAP_HOST:-dovecot}"
export SOGO_IMAP_PORT="${SOGO_IMAP_PORT:-143}"
export SOGO_SMTP_HOST="${SOGO_SMTP_HOST:-postfix}"
export SOGO_SMTP_PORT="${SOGO_SMTP_PORT:-587}"
export SOGO_SIEVE_HOST="${SOGO_SIEVE_HOST:-dovecot}"
export SOGO_MEMCACHED_HOST="${SOGO_MEMCACHED_HOST:-memcached}"
export SOGO_TIMEZONE="${SOGO_TIMEZONE:-Asia/Jakarta}"
export SOGO_LANGUAGE="${SOGO_LANGUAGE:-English}"

require_non_empty_var SOGO_DB_PASSWORD ${SOGO_DB_PASSWORD}

# Wait for backend services.
bash /usr/local/bin/wait_for_service.sh "${SOGO_DB_HOST}" "${SOGO_DB_PORT}" 60
bash /usr/local/bin/wait_for_service.sh "${SOGO_IMAP_HOST}" "${SOGO_IMAP_PORT}" 60
bash /usr/local/bin/wait_for_service.sh "${SOGO_SMTP_HOST}" "${SOGO_SMTP_PORT}" 60
bash /usr/local/bin/wait_for_service.sh "${SOGO_MEMCACHED_HOST}" "11211" 60

# Message size limit (in KB).
if [[ -n "${MESSAGE_SIZE_LIMIT_IN_MB}" ]]; then
    SOGO_MESSAGE_SIZE_LIMIT="$((MESSAGE_SIZE_LIMIT_IN_MB * 1024))"
else
    SOGO_MESSAGE_SIZE_LIMIT=51200
fi
export SOGO_MESSAGE_SIZE_LIMIT

# Make sure required directories exist.
install -d -o sogo -g sogo -m 0750 /run/sogo /var/lib/sogo /var/log/sogo /var/spool/sogo

# Generate config from template.
envsubst < ${SOGO_CONF_TEMPLATE} > ${SOGO_CONF}
chown sogo:sogo ${SOGO_CONF}
chmod 0640 ${SOGO_CONF}
unset SOGO_DB_PASSWORD

# Remove leftover pid file.
rm -f /run/sogo/sogo.pid

# Mirror SOGo logs to stdout for docker logs.
tail -F /var/log/sogo/sogo.log &
_tail_pid="$!"

trap "kill ${_tail_pid}" TERM INT

LOG "Starting SOGo (${SOGO_TIMEZONE})."
exec runuser -u sogo -- /usr/sbin/sogod \
    -WONoDetach YES \
    -WOPort 0.0.0.0:20000 \
    -WOPidFile /run/sogo/sogo.pid
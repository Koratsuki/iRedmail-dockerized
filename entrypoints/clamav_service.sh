#!/bin/bash
# ClamAV service entrypoint.

. /docker/functions.sh

CLAMAV_DB_DIR='/var/lib/clamav'
CLAMD_CONF='/etc/clamav/clamd.conf'
FRESHCLAM_CONF='/etc/clamav/freshclam.conf'

# Check and create database directory.
[[ -d ${CLAMAV_DB_DIR} ]] || mkdir -p ${CLAMAV_DB_DIR}
chown -R clamav:clamav ${CLAMAV_DB_DIR}

# Remove default logrotate files to avoid duplicates.
rm -f /etc/logrotate.d/clamav-daemon /etc/logrotate.d/clamav-freshclam

# Check if DB files exist.
_ready_to_start=YES
for f in bytecode.cvd main.cvd; do
    if [[ ! -f ${CLAMAV_DB_DIR}/${f} ]]; then
        _ready_to_start=NO
    fi
done
if [[ ! -f ${CLAMAV_DB_DIR}/daily.cvd ]] && [[ ! -f ${CLAMAV_DB_DIR}/daily.cld ]]; then
    _ready_to_start=NO
fi

if [[ X"${_ready_to_start}" == X'NO' ]]; then
    LOG "Running freshclam (initial download)..."
    freshclam --user=clamav
fi

# Create clamd run directory.
install -d -o clamav -g clamav -m 0755 /run/clamav/

# Start freshclam in background.
LOG "Starting freshclam in background."
freshclam --checks=1 --daemon --user=clamav --config-file=${FRESHCLAM_CONF} &

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting ClamAV daemon."
exec clamd --config-file=${CLAMD_CONF}

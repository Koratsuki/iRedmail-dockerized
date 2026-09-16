#!/bin/bash
# Wait for a TCP service to be available.
# Usage: wait_for_service <host> <port> [timeout_seconds]

HOST="${1}"
PORT="${2}"
TIMEOUT="${3:-60}"

if [[ -z "${HOST}" || -z "${PORT}" ]]; then
    echo "[iRedMail] ERROR: wait_for_service requires <host> and <port>."
    exit 1
fi

echo "[iRedMail] Waiting for ${HOST}:${PORT} ..."

for i in $(seq 1 "${TIMEOUT}"); do
    if bash -c "echo >/dev/tcp/${HOST}/${PORT}" 2>/dev/null; then
        echo "[iRedMail] ${HOST}:${PORT} is ready."
        exit 0
    fi
    sleep 1
done

echo "[iRedMail] ERROR: ${HOST}:${PORT} not ready after ${TIMEOUT}s."
exit 1

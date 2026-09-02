#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>
# Purpose: Run the all-in-one container.
#
# This file is managed by iRedMail Team <support@iredmail.org> with Ansible,
# please do __NOT__ modify it manually.
#

PWD="$(pwd)"
CONF="${PWD}/.env"

if [[ ! -e ${CONF} ]]; then
    echo "ERROR: Config file ${CONF} doesn't exist."
    echo "ERROR: Please create it first."
    exit 255
fi

. ${CONF}


docker compose up -d --remove-orphans

echo "Data created on this volume:"
docker compose ls --format json \
  | jq -r '.[].Name' \
  | while read project; do
      docker volume ls -q \
        | grep "^${project}_" \
        | xargs -r -I {} docker volume inspect {} \
          --format '{{.Name}} -> {{.Mountpoint}}'
    done

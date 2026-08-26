#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>

. /docker/entrypoints/functions.sh

# Disable imklog module.
${CMD_PERL} 's/(.*imklog.*)/#${1}/g' /etc/rsyslog.conf

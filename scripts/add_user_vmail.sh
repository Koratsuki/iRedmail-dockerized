#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>

groupadd --gid 2000 vmail
useradd \
    --uid 2000 \
    --gid vmail \
    --shell /sbin/nologin \
    vmail

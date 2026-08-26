#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>

groupadd --gid 2001 iredadmin
useradd \
    --uid 2001 \
    --gid iredadmin \
    --shell /sbin/nologin \
    iredadmin

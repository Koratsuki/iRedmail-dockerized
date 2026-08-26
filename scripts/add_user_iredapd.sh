#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>

groupadd --gid 2002 iredapd
useradd \
    --uid 2002 \
    --gid iredapd \
    --shell /sbin/nologin \
    iredapd

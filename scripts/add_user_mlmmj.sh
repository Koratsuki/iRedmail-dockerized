#!/bin/bash
# Author: Zhang Huangbin <zhb@iredmail.org>

groupadd --gid 2003 mlmmj
useradd \
    --uid 2003 \
    --gid mlmmj \
    --shell /sbin/nologin \
    mlmmj

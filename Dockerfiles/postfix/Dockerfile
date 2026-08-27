FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg wget \
        openssl rsyslog mailutils less iproute2 \
        postfix postfix-pcre postfix-mysql libsasl2-modules \
        mlmmj altermime \
        uwsgi uwsgi-plugin-python3 python3-requests python3-pymysql \
        python3-webpy \
        python3-psycopg2 python3-ldap python3-more-itertools && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN addgroup --gid 2000 vmail && \
    adduser --uid 2000 --gid 2000 --disabled-password --home /var/vmail vmail && \
    addgroup --gid 2003 mlmmj && \
    adduser --uid 2003 --gid 2003 --disabled-password --home /var/vmail/mlmmj mlmmj

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/wait_for_service
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/postfix/ /etc/postfix/
COPY ./config/etc/rsyslog.d/ /etc/rsyslog.d/
COPY ./opt/iredmail/custom/postfix/ /opt/iredmail/custom/postfix/
COPY ./opt/iredmail/bin/ /opt/iredmail/bin/

# Download and install mlmmjadmin 3.6.3.
RUN wget -q https://github.com/iredmail/mlmmjadmin/archive/3.6.3.tar.gz -O /tmp/mlmmjadmin.tar.gz && \
    tar xzf /tmp/mlmmjadmin.tar.gz -C /opt && \
    rm -f /tmp/mlmmjadmin.tar.gz && \
    ln -s /opt/mlmmjadmin-3.6.3 /opt/mlmmjadmin && \
    chown -R mlmmj:mlmmj /opt/mlmmjadmin-3.6.3 && \
    chmod -R 0500 /opt/mlmmjadmin-3.6.3

# Copy mlmmjadmin settings template.
COPY ./config/opt/mlmmjadmin-3.6.3/settings.py /opt/mlmmjadmin-3.6.3/settings.py

COPY ./entrypoints/postfix_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service

EXPOSE 25 465 587

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

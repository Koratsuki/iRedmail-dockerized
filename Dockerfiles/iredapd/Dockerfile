FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg wget \
        openssl rsyslog iproute2 \
        python3-pip \
        python3-webpy \
        python3-sqlalchemy python3-dnspython python3-pymysql \
        python3-ldap python3-psycopg2 python3-more-itertools \
        python3-multipart python3-requests && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN addgroup --gid 2002 iredapd && \
    adduser --uid 2002 --gid 2002 --disabled-password --home /opt/iRedAPD-6.2 iredapd

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/wait_for_service
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config/etc/logrotate.d/ /etc/logrotate.d/

# Download and install iRedAPD 6.2.
RUN wget -q https://github.com/iredmail/iRedAPD/archive/6.2.tar.gz -O /tmp/iredapd.tar.gz && \
    tar xzf /tmp/iredapd.tar.gz -C /opt && \
    rm -f /tmp/iredapd.tar.gz && \
    ln -s /opt/iRedAPD-6.2 /opt/iredapd && \
    chown -R iredapd:iredapd /opt/iRedAPD-6.2 && \
    chmod -R 0500 /opt/iRedAPD-6.2

# Copy iRedAPD settings template.
COPY ./config/opt/iRedAPD-6.2/settings.py /opt/iRedAPD-6.2/settings.py

COPY ./entrypoints/iredapd_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service

EXPOSE 7777 7778 7779

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

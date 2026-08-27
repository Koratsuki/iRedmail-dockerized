FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg \
        openssl rsyslog \
        fail2ban bind9-dnsutils iptables && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/wait_for_service
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/fail2ban/ /etc/fail2ban/
COPY ./config/etc/logrotate.d/ /etc/logrotate.d/
COPY ./opt/iredmail/bin/fail2ban/ /opt/iredmail/bin/fail2ban/

COPY ./entrypoints/fail2ban_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

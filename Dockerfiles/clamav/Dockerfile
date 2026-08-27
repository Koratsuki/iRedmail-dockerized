FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg \
        openssl rsyslog iproute2 \
        clamav-freshclam clamav-daemon && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/clamav/ /etc/clamav/

COPY ./entrypoints/clamav_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3310

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg \
        openssl rsyslog iproute2 \
        amavisd-new libcrypt-openssl-rsa-perl libmail-dkim-perl \
        altermime arj nomarch cpio liblz4-tool lzop cabextract \
        p7zip-full rpm libmail-spf-perl unrar-free pax \
        libdbd-mysql-perl spamassassin && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN addgroup --gid 2000 vmail && \
    adduser --uid 2000 --gid 2000 --disabled-password --home /var/vmail vmail

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/wait_for_service
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/amavis/ /etc/amavis/
COPY ./config-docker/etc/spamassassin/ /etc/spamassassin/

COPY ./entrypoints/amavisd_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service

EXPOSE 10024 10026 10027 9998

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

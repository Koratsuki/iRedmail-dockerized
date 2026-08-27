FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg \
        openssl rsyslog iproute2 \
        dovecot-core dovecot-imapd dovecot-pop3d dovecot-lmtpd \
        dovecot-managesieved dovecot-sieve dovecot-mysql \
        dovecot-fts-xapian && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN addgroup --gid 2000 vmail && \
    adduser --uid 2000 --gid 2000 --disabled-password --home /var/vmail vmail

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/wait_for_service
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/dovecot/ /etc/dovecot/
COPY ./config/etc/spamassassin/ /etc/spamassassin/
COPY ./opt/iredmail/bin/dovecot/ /opt/iredmail/bin/dovecot/

COPY ./entrypoints/dovecot_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service

EXPOSE 143 993 110 995 4190 12346 24 12340

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

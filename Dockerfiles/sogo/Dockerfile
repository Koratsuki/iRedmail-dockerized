FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        gnupg wget apt-transport-https ca-certificates gettext-base && \
    rm -rf /var/lib/apt/lists/*

# Add SOGo GPG key.
RUN wget -qO- "https://keys.openpgp.org/vks/v1/by-fingerprint/74FFC6D72B925A34B5D356BDF8A27B36A6E2EAE9" \
    | gpg --dearmor -o /usr/share/keyrings/alinto-sogo.gpg

# Add SOGo nightly repository.
RUN printf "Types: deb\nURIs: https://packagingv2.sogo.nu/sogo-nightly-debian/\nSuites: trixie\nComponents: main\nSigned-By: /usr/share/keyrings/alinto-sogo.gpg\n" \
    > /etc/apt/sources.list.d/SOGo.sources

# Install SOGo.
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        sogo \
        cron \
        iproute2 && \
    rm -rf /var/lib/apt/lists/*

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config-docker/etc/sogo/sogo.conf.template /etc/sogo/sogo.conf.template

COPY ./entrypoints/sogo_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service.sh

EXPOSE 20000

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]
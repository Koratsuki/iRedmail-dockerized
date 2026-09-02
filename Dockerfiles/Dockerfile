#
# This file is managed by iRedMail Team <support@iredmail.org> with Ansible,
# please do __NOT__ modify it manually.
#

# Run all applications in one container.
FROM ubuntu:noble
LABEL maintainer.original="Zhang Huangbin <zhb@iredmail.org>" \
      maintainer.modified="Syarif Hidayat <syarif.hidayat@genizu.cm>" \
      version="1.0" \
      description="Custom iRedMail Docker image with modifications, built to always install the latest available packages for improved security and stability."


EXPOSE 80 443 25 465 587 143 993 110 995 4190

ARG ENTRYPOINTS_DIR=/docker/entrypoints
ARG SCRIPTS_DIR=/docker/scripts
ARG MARIADB_PRE_START_SCRIPTS_DIR=/docker/mariadb/pre_start

RUN mkdir -p \
        ${ENTRYPOINTS_DIR} \
        ${SCRIPTS_DIR} \
        ${MARIADB_PRE_START_SCRIPTS_DIR}

#
# Add system accounts and install packages.
#
COPY ./scripts/*.sh ${SCRIPTS_DIR}/

RUN /bin/sh ${SCRIPTS_DIR}/add_user_vmail.sh && \
    /bin/sh ${SCRIPTS_DIR}/add_user_mlmmj.sh && \
    /bin/sh ${SCRIPTS_DIR}/add_user_iredapd.sh && \
    /bin/sh ${SCRIPTS_DIR}/add_user_iredadmin.sh 
# remove original package instaler script and put it in Dockerfile instead
#    /bin/sh ${SCRIPTS_DIR}/install_all_pkgs.sh && \
ENV DEBIAN_FRONTEND=noninteractive
ENV WEB_APP_ROOTDIR=/opt/www

# Optional: pin exact versions with --build-arg, e.g.
#   docker build --build-arg IREDAPD_VERSION=5.3 \
#                --build-arg MLMMJADMIN_VERSION=3.1.7 \
#                --build-arg IREDADMIN_VERSION=2.8.1 ...
# Leave any of these unset (default) to fetch that project's latest tag at build time.
ARG IREDAPD_VERSION=
ARG MLMMJADMIN_VERSION=
ARG IREDADMIN_VERSION=
ARG ROUNDCUBE_VERSION=

# Refresh package index and upgrade base image once, up front.
# All subsequent `apt-get install` layers reuse this same index.
RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y apt-utils rsyslog && \
    apt-get clean

# --- Base / common tools ---
RUN apt-get install -y --no-install-recommends \
        wget gpg-agent supervisor mailutils less vim-tiny \
        apt-transport-https bzip2 cron ca-certificates curl dbus dirmngr \
        gzip openssl python3-apt python3-setuptools rsyslog \
        software-properties-common unzip python3-pymysql python3-psycopg2

# --- MySQL / MariaDB ---
RUN apt-get install -y --no-install-recommends \
        mariadb-server

# --- Nginx ---
RUN apt-get install -y --no-install-recommends \
        nginx

# --- PHP-FPM ---
RUN apt-get install -y --no-install-recommends \
        php-fpm php-cli

# --- Postfix ---
RUN apt-get install -y --no-install-recommends \
        postfix postfix-pcre libsasl2-modules postfix-mysql

# --- Dovecot ---
RUN apt-get install -y --no-install-recommends \
        dovecot-imapd dovecot-pop3d dovecot-lmtpd dovecot-managesieved \
        dovecot-sieve dovecot-mysql dovecot-fts-xapian

# --- Amavisd ---
RUN apt-get install -y --no-install-recommends \
        amavisd-new libcrypt-openssl-rsa-perl libmail-dkim-perl altermime \
        arj nomarch cpio liblz4-tool lzop cabextract p7zip-full rpm \
        libmail-spf-perl unrar-free pax libdbd-mysql-perl

# --- SpamAssassin ---
RUN apt-get install -y --no-install-recommends \
        spamassassin

# --- ClamAV ---
RUN apt-get install -y --no-install-recommends \
        clamav-freshclam clamav-daemon

# --- iRedAPD ---
RUN apt-get install -y --no-install-recommends \
        python3-sqlalchemy python3-dnspython python3-pymysql python3-ldap \
        python3-psycopg2 python3-more-itertools python3-multipart

# --- iRedAdmin ---
RUN apt-get install -y --no-install-recommends \
        python3-jinja2 python3-netifaces python3-bcrypt python3-dnspython \
        python3-simplejson python3-more-itertools

# --- mlmmj ---
RUN apt-get install -y --no-install-recommends \
        mlmmj altermime

# --- mlmmjadmin ---
RUN apt-get install -y --no-install-recommends \
        uwsgi uwsgi-plugin-python3 python3-requests python3-pymysql \
        python3-psycopg2 python3-ldap python3-more-itertools

# --- fail2ban ---
RUN apt-get install -y --no-install-recommends \
        fail2ban bind9-dnsutils iptables

# --- Roundcube (PHP deps) ---
RUN apt-get install -y --no-install-recommends \
        php-bz2 php-curl php-gd php-imap php-intl php-json php-ldap \
        php-mbstring php-mysql php-pgsql php-pspell php-xml php-zip \
        mcrypt mariadb-client aspell

# Clean up apt caches/lists once, after all installs.
RUN apt-get autoclean && rm -rf /var/lib/apt/lists/*

RUN mkdir -p ${WEB_APP_ROOTDIR}

# --- iRedAPD (app code) ---
# Resolve the latest tag from GitHub at build time unless IREDAPD_VERSION
# was passed via --build-arg.
RUN set -e; \
    if [ -z "${IREDAPD_VERSION}" ]; then \
        IREDAPD_VERSION=$(wget -qO- "https://api.github.com/repos/iredmail/iRedAPD/tags" \
            | grep '"name":' | head -1 | sed -E 's/.*"([^"]+)".*/\1/'); \
    fi; \
    echo "Installing iRedAPD ${IREDAPD_VERSION}"; \
    wget -c -q https://github.com/iredmail/iRedAPD/archive/refs/tags/${IREDAPD_VERSION}.tar.gz \
        -O ${IREDAPD_VERSION}.tar.gz && \
    tar xzf ${IREDAPD_VERSION}.tar.gz -C /opt && rm -f ${IREDAPD_VERSION}.tar.gz && \
    mv /opt/iRedAPD-${IREDAPD_VERSION} /opt/iRedAPD-latest && \
    ln -s /opt/iRedAPD-latest /opt/iredapd && \
    touch /opt/iRedAPD-latest/custom_settings.py && \
    chown -R iredapd:iredapd /opt/iRedAPD-latest && \
    chmod -R 0500 /opt/iRedAPD-latest

# --- mlmmjadmin (app code) ---
# Resolve the latest tag from GitHub at build time unless MLMMJADMIN_VERSION
# was passed via --build-arg.
RUN set -e; \
    if [ -z "${MLMMJADMIN_VERSION}" ]; then \
        MLMMJADMIN_VERSION=$(wget -qO- "https://api.github.com/repos/iredmail/mlmmjadmin/tags" \
            | grep '"name":' | head -1 | sed -E 's/.*"([^"]+)".*/\1/'); \
    fi; \
    echo "Installing mlmmjadmin ${MLMMJADMIN_VERSION}"; \
    wget -c -q https://github.com/iredmail/mlmmjadmin/archive/refs/tags/${MLMMJADMIN_VERSION}.tar.gz \
        -O ${MLMMJADMIN_VERSION}.tar.gz && \
    tar zxf ${MLMMJADMIN_VERSION}.tar.gz -C /opt && rm -f ${MLMMJADMIN_VERSION}.tar.gz && \
    mv /opt/mlmmjadmin-${MLMMJADMIN_VERSION} /opt/mlmmjadmin-latest && \
    ln -s /opt/mlmmjadmin-latest /opt/mlmmjadmin && \
    chown -R mlmmj:mlmmj /opt/mlmmjadmin-latest && \
    chmod -R 0500 /opt/mlmmjadmin-latest

# --- Roundcube (app code) ---
# Roundcube publishes formal GitHub Releases, so use releases/latest
# unless ROUNDCUBE_VERSION was passed via --build-arg.
RUN set -e; \
    if [ -z "${ROUNDCUBE_VERSION}" ]; then \
        ROUNDCUBE_VERSION=$(wget -qO- "https://api.github.com/repos/roundcube/roundcubemail/releases/latest" \
            | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'); \
    fi; \
    echo "Installing Roundcube ${ROUNDCUBE_VERSION}"; \
    wget -c -q https://github.com/roundcube/roundcubemail/releases/download/${ROUNDCUBE_VERSION}/roundcubemail-${ROUNDCUBE_VERSION}-complete.tar.gz && \
    tar zxf roundcubemail-${ROUNDCUBE_VERSION}-complete.tar.gz -C ${WEB_APP_ROOTDIR} && \
    rm -f roundcubemail-${ROUNDCUBE_VERSION}-complete.tar.gz && \
    mv ${WEB_APP_ROOTDIR}/roundcubemail-${ROUNDCUBE_VERSION} ${WEB_APP_ROOTDIR}/roundcubemail-latest && \
    ln -s ${WEB_APP_ROOTDIR}/roundcubemail-latest ${WEB_APP_ROOTDIR}/roundcubemail && \
    chown -R root:root ${WEB_APP_ROOTDIR}/roundcubemail-latest && \
    chmod -R 0755 ${WEB_APP_ROOTDIR}/roundcubemail-latest && \
    cd ${WEB_APP_ROOTDIR}/roundcubemail-latest && \
    chown -R www-data:www-data temp logs 
 #   chmod 0000 CHANGELOG.md INSTALL LICENSE README* UPGRADING installer SQL

# --- iRedAdmin (app code) ---
# Resolve the latest release tag from GitHub at build time instead of
# hardcoding a version. Pass --build-arg IREDADMIN_VERSION=x.y.z to pin
# a specific release instead (see ARG below).
RUN set -e; \
    if [ -z "${IREDADMIN_VERSION}" ]; then \
        IREDADMIN_VERSION=$(wget -qO- "https://api.github.com/repos/iredmail/iRedAdmin/tags" \
            | grep '"name":' | head -1 | sed -E 's/.*"([^"]+)".*/\1/'); \
    fi; \
    echo "Installing iRedAdmin ${IREDADMIN_VERSION}"; \
    wget -c -q https://github.com/iredmail/iRedAdmin/archive/refs/tags/${IREDADMIN_VERSION}.tar.gz && \
    tar xzf ${IREDADMIN_VERSION}.tar.gz -C ${WEB_APP_ROOTDIR} && rm -f ${IREDADMIN_VERSION}.tar.gz && \
    mv ${WEB_APP_ROOTDIR}/iRedAdmin-${IREDADMIN_VERSION} ${WEB_APP_ROOTDIR}/iRedAdmin-latest && \
    ln -s ${WEB_APP_ROOTDIR}/iRedAdmin-latest ${WEB_APP_ROOTDIR}/iredadmin && \
    chown -R iredadmin:iredadmin ${WEB_APP_ROOTDIR}/iRedAdmin-latest && \
    chmod -R 0555 ${WEB_APP_ROOTDIR}/iRedAdmin-latest

RUN    rm -rf ${SCRIPTS_DIR}



# MariaDB pre-start scripts.
COPY ./scripts/mariadb/pre_start/. ${MARIADB_PRE_START_SCRIPTS_DIR}/

#additional required step need to move after stable
#reqired by antispam
RUN apt-get update -y && apt-get install -y opendkim opendkim-tools
#required by iredadmin
RUN apt-get install python3-passlib

RUN echo 202809020425
#
# Copy config files
#
COPY ./config/. /

#
# entrypoint scripts
#
COPY ./entrypoints/. ${ENTRYPOINTS_DIR}/
COPY ./env.example ${ENTRYPOINTS_DIR}/settings.conf

# Main entrypoint script.
COPY ./entrypoints/all_in_one.sh /entrypoint.sh

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/supervisord.conf"]

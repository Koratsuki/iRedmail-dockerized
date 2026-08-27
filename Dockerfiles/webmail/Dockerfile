FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg wget \
        openssl rsyslog mailutils less \
        nginx php8.3-fpm php8.3-cli \
        php8.3-bz2 php8.3-curl php8.3-gd php8.3-imap \
        php8.3-intl php8.3-ldap php8.3-mbstring php8.3-mysql \
        php8.3-pgsql php8.3-pspell php8.3-xml php8.3-zip mcrypt \
        mariadb-client aspell \
        python3-webpy python3-pymysql python3-multipart \
        python3-jinja2 python3-netifaces python3-bcrypt python3-dnspython \
        python3-simplejson python3-more-itertools python3-passlib \
        uwsgi uwsgi-plugin-python3 && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

RUN addgroup --gid 2000 vmail && \
    adduser --uid 2000 --gid 2000 --disabled-password --home /var/vmail vmail && \
    addgroup --gid 2001 iredadmin && \
    adduser --uid 2001 --gid 2001 --disabled-password --home /opt/www/iRedAdmin-2.8.1 iredadmin

COPY ./scripts/shared/wait_for_service.sh /usr/local/bin/
COPY ./scripts/shared/common_functions.sh /docker/functions.sh

COPY ./config/etc/nginx/ /etc/nginx/
COPY ./config/etc/php/ /etc/php/
COPY ./config/etc/logrotate.d/ /etc/logrotate.d/

# Download and install Roundcube 1.7.3.
RUN mkdir -p /opt/www && \
    wget -q https://github.com/roundcube/roundcubemail/releases/download/1.7.3/roundcubemail-1.7.3-complete.tar.gz -O /tmp/roundcube.tar.gz && \
    tar xzf /tmp/roundcube.tar.gz -C /opt/www && \
    rm -f /tmp/roundcube.tar.gz && \
    ln -s /opt/www/roundcubemail-1.7.3 /opt/www/roundcubemail && \
    chown -R root:root /opt/www/roundcubemail-1.7.3 && \
    chmod -R 0755 /opt/www/roundcubemail-1.7.3 && \
    cd /opt/www/roundcubemail-1.7.3 && \
    chown -R www-data:www-data temp logs && \
    chmod 0000 CHANGELOG* INSTALL* LICENSE* README* UPGRADING* installer SQL 2>/dev/null || true

# Download and install iRedAdmin 2.8.1 (open source).
RUN wget -q https://github.com/iredmail/iRedAdmin/archive/2.8.1.tar.gz -O /tmp/iredadmin.tar.gz && \
    tar xzf /tmp/iredadmin.tar.gz -C /opt/www && \
    rm -f /tmp/iredadmin.tar.gz && \
    ln -s /opt/www/iRedAdmin-2.8.1 /opt/www/iredadmin && \
    chown -R iredadmin:iredadmin /opt/www/iRedAdmin-2.8.1 && \
    chmod -R 0555 /opt/www/iRedAdmin-2.8.1

# Patch iRedAdmin iredpwd.py to use Python crypt instead of doveadm (not available in webmail container).
COPY ./scripts/patch_iredpwd.py /tmp/patch_iredpwd.py
RUN python3 /tmp/patch_iredpwd.py

# Copy config templates for Roundcube and iRedAdmin.
COPY ./config/opt/www/roundcubemail-1.7.3/config/config.inc.php /opt/www/roundcubemail-1.7.3/config/config.inc.php
COPY ./config/opt/www/roundcubemail-1.7.3/plugins/ /opt/www/roundcubemail-1.7.3/plugins/
COPY ./config/opt/www/iRedAdmin-2.8.1/settings.py /opt/www/iRedAdmin-2.8.1/settings.py

COPY ./entrypoints/webmail_service.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /usr/local/bin/wait_for_service.sh

EXPOSE 80 443

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

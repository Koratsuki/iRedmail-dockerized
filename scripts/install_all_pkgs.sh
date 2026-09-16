#!/bin/bash
# Purpose: Install all packages for a ALL-IN-ONE docker image.
# Updated for Ubuntu 24.04 (Noble Numbat) with PHP 8.3

export DEBIAN_FRONTEND='noninteractive'

# Required binary packages.
PKGS_BASE="apt-transport-https bzip2 cron ca-certificates curl dbus dirmngr gnupg gzip openssl python3-apt python3-setuptools rsyslog software-properties-common unzip python3-pymysql python3-psycopg2"
PKGS_MYSQL="mariadb-server mariadb-client"
PKGS_NGINX="nginx"
PKGS_PHP_FPM="php8.3-fpm php8.3-cli"
PKGS_POSTFIX="postfix postfix-pcre libsasl2-modules postfix-mysql"
PKGS_DOVECOT="dovecot-imapd dovecot-pop3d dovecot-lmtpd dovecot-managesieved dovecot-sieve dovecot-mysql dovecot-fts-xapian"
PKGS_AMAVISD="amavisd-new libcrypt-openssl-rsa-perl libmail-dkim-perl altermime arj nomarch cpio liblz4-tool lzop cabextract p7zip-full rpm libmail-spf-perl unrar-free pax libdbd-mysql-perl"
PKGS_SPAMASSASSIN="spamassassin"
PKGS_CLAMAV="clamav-freshclam clamav-daemon"
PKGS_IREDAPD="python3-sqlalchemy python3-dnspython python3-pymysql python3-ldap python3-psycopg2 python3-more-itertools python3-multipart"
PKGS_IREDADMIN="python3-jinja2 python3-netifaces python3-bcrypt python3-dnspython python3-simplejson python3-more-itertools python3-passlib"
PKGS_MLMMJ="mlmmj altermime"
PKGS_MLMMJADMIN="uwsgi uwsgi-plugin-python3 python3-requests python3-pymysql python3-psycopg2 python3-ldap python3-more-itertools"
PKGS_FAIL2BAN="fail2ban bind9-dnsutils iptables"
PKGS_ROUNDCUBE="php8.3-bz2 php8.3-curl php8.3-gd php8.3-imap php8.3-intl php8.3-ldap php8.3-mbstring php8.3-mysql php8.3-pgsql php8.3-pspell php8.3-xml php8.3-zip mcrypt mariadb-client aspell"
PKGS_ALL="wget gpg-agent supervisor mailutils less vim-tiny
    ${PKGS_BASE}
    ${PKGS_MYSQL}
    ${PKGS_NGINX}
    ${PKGS_PHP_FPM}
    ${PKGS_POSTFIX}
    ${PKGS_DOVECOT}
    ${PKGS_AMAVISD}
    ${PKGS_SPAMASSASSIN}
    ${PKGS_CLAMAV}
    ${PKGS_IREDAPD}
    ${PKGS_IREDADMIN}
    ${PKGS_MLMMJ}
    ${PKGS_MLMMJADMIN}
    ${PKGS_FAIL2BAN}
    ${PKGS_ROUNDCUBE}"

# Required directories.
export WEB_APP_ROOTDIR="/opt/www"

# Upgrade all packages.
apt-get update && apt-get upgrade -y

echo "Install base packages."
apt-get install -y apt-utils rsyslog

echo "Install packages: ${PKGS_ALL}"
apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends ${PKGS_ALL}
apt-get clean && apt-get autoclean && rm -rf /var/lib/apt/lists/*

# Create required directories.
mkdir -p ${WEB_APP_ROOTDIR}

# Install iRedAPD 6.1.
wget -c -q https://github.com/iredmail/iRedAPD/archive/6.1.tar.gz && \
tar xzf 6.1.tar.gz -C /opt && \
rm -f 6.1.tar.gz && \
ln -s /opt/iRedAPD-6.1 /opt/iredapd && \
chown -R iredapd:iredapd /opt/iRedAPD-6.1 && \
chmod -R 0500 /opt/iRedAPD-6.1

# Install mlmmjadmin 3.6.3.
wget -c -q https://github.com/iredmail/mlmmjadmin/archive/3.6.3.tar.gz && \
tar zxf 3.6.3.tar.gz -C /opt && \
rm -f 3.6.3.tar.gz && \
ln -s /opt/mlmmjadmin-3.6.3 /opt/mlmmjadmin && \
cd /opt/mlmmjadmin-3.6.3 && \
chown -R mlmmj:mlmmj /opt/mlmmjadmin-3.6.3 && \
chmod -R 0500 /opt/mlmmjadmin-3.6.3

# Install Roundcube 1.7.4.
wget -c -q https://github.com/roundcube/roundcubemail/releases/download/1.7.4/roundcubemail-1.7.4-complete.tar.gz && \
tar zxf roundcubemail-1.7.4-complete.tar.gz -C /opt/www && \
rm -f roundcubemail-1.7.4-complete.tar.gz && \
ln -s /opt/www/roundcubemail-1.7.4 /opt/www/roundcubemail && \
chown -R root:root /opt/www/roundcubemail-1.7.4 && \
chmod -R 0755 /opt/www/roundcubemail-1.7.4 && \
cd /opt/www/roundcubemail-1.7.4 && \
chown -R www-data:www-data temp logs && \
chmod 0000 CHANGELOG.md INSTALL LICENSE README* UPGRADING installer SQL

# Install iRedAdmin 2.8.1 (open source edition).
wget -c -q https://github.com/iredmail/iRedAdmin/archive/2.8.1.tar.gz && \
tar xzf 2.8.1.tar.gz -C /opt/www && \
rm -f 2.8.1.tar.gz && \
ln -s /opt/www/iRedAdmin-2.8.1 /opt/www/iredadmin && \
chown -R iredadmin:iredadmin /opt/www/iRedAdmin-2.8.1 && \
chmod -R 0555 /opt/www/iRedAdmin-2.8.1

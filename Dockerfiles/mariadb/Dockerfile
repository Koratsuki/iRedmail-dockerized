FROM ubuntu:noble

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        apt-transport-https ca-certificates cron curl dbus gnupg \
        openssl python3-pymysql mariadb-server mariadb-client rsyslog && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

COPY ./scripts/add_user_vmail.sh /tmp/
RUN /tmp/add_user_vmail.sh && rm -f /tmp/add_user_vmail.sh

COPY ./scripts/mariadb/pre_start/. /docker/mariadb/pre_start/
COPY ./scripts/shared/common_functions.sh /docker/functions.sh
COPY ./entrypoints/functions.sh /docker/entrypoints/functions.sh
COPY ./config/etc/mysql/my.cnf /etc/mysql/my.cnf

COPY ./entrypoints/mariadb_init.sh /entrypoint_init.sh
COPY ./entrypoints/mariadb_service.sh /entrypoint.sh
RUN chmod +x /entrypoint_init.sh /entrypoint.sh

EXPOSE 3306

ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]

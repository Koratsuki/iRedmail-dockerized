#!/bin/bash
# Amavisd + SpamAssassin service entrypoint.

. /docker/functions.sh

AMAVISD_CONF="/etc/amavis/conf.d/50-user"
AMAVISD_CUSTOM_CONF_DIR="/opt/iredmail/custom/amavisd"
SPAMASSASSIN_CONF_LOCAL="/etc/spamassassin/local.cf"

require_non_empty_var HOSTNAME ${HOSTNAME}
require_non_empty_var FIRST_MAIL_DOMAIN ${FIRST_MAIL_DOMAIN}
require_non_empty_var AMAVISD_DB_PASSWORD ${AMAVISD_DB_PASSWORD}
require_non_empty_var SA_BAYES_DB_PASSWORD ${SA_BAYES_DB_PASSWORD}

# Wait for dependencies.
wait_for_service "${SQL_SERVER_ADDRESS:-mariadb}" "${SQL_SERVER_PORT:-3306}" 60
wait_for_service clamav 3310 120

# Create required directories.
for d in /var/spool/amavisd /var/spool/amavisd/tmp /var/spool/amavisd/quarantine \
    /var/spool/amavisd/db /var/spool/amavisd/var \
    ${AMAVISD_CUSTOM_CONF_DIR} \
    /opt/iredmail/custom/amavisd/dkim \
    /opt/iredmail/custom/spamassassin; do
    [[ -d ${d} ]] || mkdir -p ${d}
done

chown -R amavis:amavis /var/spool/amavisd
chown root:root ${AMAVISD_CUSTOM_CONF_DIR}
chown amavis:amavis /opt/iredmail/custom/amavisd/dkim
chown root:root /opt/iredmail/custom/spamassassin

# Generate DKIM key for first mail domain.
DKIM_KEY="/opt/iredmail/custom/amavisd/dkim/${FIRST_MAIL_DOMAIN}.pem"
if [[ ! -f ${DKIM_KEY} ]]; then
    LOG "Generating DKIM key for ${FIRST_MAIL_DOMAIN}."
    /usr/sbin/amavisd genrsa ${DKIM_KEY} 1024
fi
touch_files amavis amavis 0400 ${DKIM_KEY}
touch_files amavis amavis 0640 ${SPAMASSASSIN_CONF_LOCAL} /etc/spamassassin/razor.conf

# Update parameters.
${CMD_SED} "s#PH_HOSTNAME#${HOSTNAME}#g" ${AMAVISD_CONF}
${CMD_SED} "s#PH_FIRST_MAIL_DOMAIN#${FIRST_MAIL_DOMAIN}#g" ${AMAVISD_CONF}
${CMD_SED} "s#PH_SQL_SERVER_ADDRESS#${SQL_SERVER_ADDRESS:-mariadb}#g" ${AMAVISD_CONF} ${SPAMASSASSIN_CONF_LOCAL}
${CMD_SED} "s#PH_SQL_SERVER_PORT#${SQL_SERVER_PORT:-3306}#g" ${AMAVISD_CONF} ${SPAMASSASSIN_CONF_LOCAL}
${CMD_SED} "s#PH_AMAVISD_DB_PASSWORD#${AMAVISD_DB_PASSWORD}#g" ${AMAVISD_CONF}
${CMD_SED} "s#PH_SA_BAYES_DB_PASSWORD#${SA_BAYES_DB_PASSWORD}#g" ${SPAMASSASSIN_CONF_LOCAL}

# Run sa-update.
LOG "Running sa-update."
sa-update -v 2>/dev/null || true

# Remove leftover pid files.
find /run -name "*.pid" | xargs rm -f {} 2>/dev/null

LOG "Starting Amavisd."
exec amavisd foreground

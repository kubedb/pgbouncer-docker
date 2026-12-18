#!/bin/sh

echo "Reloading PgBouncer..."
# shellcheck disable=SC2046

SSLMODE=$(grep -i "client_tls_sslmode" /etc/config/pgbouncer.ini | cut -c 22-)
AUTHTYPE=$(grep -i "auth_type" /etc/config/pgbouncer.ini | cut -c 13-)
PASSWORD=$(cat /var/run/pgbouncer/secret/password)
USERNAME=$(cat /var/run/pgbouncer/secret/username)

if [[ "$SSLMODE" == "verify-full" ]] || [[ "$SSLMODE" == "verify-ca" ]] || [[ "$AUTHTYPE" == "cert" ]]; then
    CONN="host=localhost port=$PGBOUNCER_LISTEN_PORT user=$USERNAME password=$PASSWORD sslmode=$SSLMODE sslrootcert=/var/run/pgbouncer/tls/serving/client/ca.crt sslcert=/var/run/pgbouncer/tls/serving/client/tls.crt sslkey=/var/run/pgbouncer/tls/serving/client/tls.key dbname=pgbouncer"
elif [[ "$SSLMODE" == "require" ]]; then
    CONN="host=localhost port=$PGBOUNCER_LISTEN_PORT user=$USERNAME password=$PASSWORD sslmode=$SSLMODE sslrootcert=/var/run/pgbouncer/tls/serving/client/ca.crt dbname=pgbouncer"
else
    CONN="host=localhost port=$PGBOUNCER_LISTEN_PORT user=$USERNAME password=$PASSWORD dbname=pgbouncer"
fi

# Since PgBouncer 1.25.0, RELOAD reports errors that happened during the reload.
# Do not report RELOADED for a reload that failed.
if ! psql "$CONN" -c RELOAD; then
    echo "RELOAD failed, see the PgBouncer log for details" >&2
    exit 1
fi

# update to reloaded status
echo RELOADED >/etc/service/pgbouncer/pb_status
sleep 1s
# revert to default status
# shellcheck disable=SC2034
echo RUNNING >/etc/service/pgbouncer/pb_status

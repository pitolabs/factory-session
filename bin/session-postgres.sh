#!/bin/sh
# session-postgres: a throwaway PostgreSQL for this session. Starts it on the first call (later calls find it running)
# and prints its URL; the data lives in /tmp and goes with the container.
#   export DATABASE_URL=$(session-postgres)
set -eu
data=/tmp/session-postgres
port=55432
[ -s "$data/PG_VERSION" ] || initdb -D "$data" -U dev --auth=trust >/dev/null
pg_ctl -D "$data" status >/dev/null 2>&1 || pg_ctl -D "$data" -l "$data.log" -o "-k /tmp -p $port" -w start >/dev/null
echo "postgresql://dev@127.0.0.1:$port/postgres"

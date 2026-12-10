#!/usr/bin/env bash
# The Postgres services/agent/tests/integration expects, at the DSN they default to.
# Nothing else stands it up -- not start.sh, not CI -- so those 37 tests silently do
# not run, and the ledger, lease and hunt-run paths go unverified.
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=correl8-agent-testdb
PORT=55432

if [ "${1:-up}" = "down" ]; then
  docker rm -f "$NAME" >/dev/null 2>&1 || true
  echo "removed $NAME"
  exit 0
fi

if ! docker ps --format '{{.Names}}' | grep -qx "$NAME"; then
  docker rm -f "$NAME" >/dev/null 2>&1 || true
  docker run -d --name "$NAME" \
    -e POSTGRES_USER=correl8 -e POSTGRES_PASSWORD=correl8 -e POSTGRES_DB=correl8_test \
    -p "$PORT:5432" postgres:16-alpine >/dev/null
fi

# Poll over TCP, not the socket: the image's first-run init serves a socket-only
# temporary server before correl8_test exists, and pg_isready would pass against it.
for _ in $(seq 60); do
  docker exec "$NAME" pg_isready -h 127.0.0.1 -p 5432 -U correl8 -d correl8_test >/dev/null 2>&1 && break
  sleep 1
done
if ! docker exec "$NAME" pg_isready -h 127.0.0.1 -p 5432 -U correl8 -d correl8_test >/dev/null 2>&1; then
  echo "$NAME did not accept TCP connections within 60s" >&2
  docker logs --tail 20 "$NAME" >&2 || true
  exit 1
fi

# Only the agent layer's own tables: these tests touch no other schema, and the
# rest of infra/database/init assumes an ordering this does not need.
for sql in 19_agent_ledger 31_agent_ledger_hash_chain 20_agent_directives 21_agent_run_leases; do
  docker exec -i "$NAME" psql -q -U correl8 -d correl8_test \
    -c "SET client_min_messages = warning" -f - < "infra/database/init/$sql.sql" >/dev/null
done

echo "postgres://correl8:correl8@localhost:$PORT/correl8_test ready"

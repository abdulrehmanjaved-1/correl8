#!/bin/sh
# Check the three database passwords, apply the schema, then set correl8_app's
# and correl8_agent's passwords. The check runs before core.upgrade logs in, so
# an empty, shared or published password never reaches the schema. A non-zero
# exit at any step stops here, and nothing waiting on this container starts.
set -eu
sh /correl8-app-password.sh --check
dir="${CORREL8_UPGRADE_DIR:?CORREL8_UPGRADE_DIR is required}"
point="$dir/restore-point"
if [ -s "$point" ]; then
    id=$(tr -d '[:space:]' < "$point")
else
    id=""
fi
# core.upgrade reads the owner password through POSTGRES_PASSWORD_FILE.
if [ -n "$id" ]; then
    python -m core.upgrade --restore-point "$id"
else
    python -m core.upgrade
fi
# postgresql-client-16 is installed off PATH. See Dockerfile.backend.
export PATH="/usr/lib/postgresql/16/bin:${PATH}"
export PGHOST="${POSTGRES_HOST:?}"
export PGPORT="${POSTGRES_PORT:-5432}"
export PGUSER="${POSTGRES_USER:?}"
export PGDATABASE="${POSTGRES_DB:?}"
exec sh /correl8-app-password.sh

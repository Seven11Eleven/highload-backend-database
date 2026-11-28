#!/usr/bin/env bash
# source me. Everything derives from the repo location, runs as the CURRENT user (no su, no root).
export SIS3_HOME="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -z "${PGBIN:-}" ]; then
  for d in /usr/lib/postgresql/*/bin /usr/pgsql-*/bin /usr/bin; do [ -x "$d/initdb" ] && PGBIN="$d"; done
fi
export PGBIN PGROOT="${PGROOT:-$SIS3_HOME/.pg}" ROWS="${ROWS:-1000000}"
export SOCK="$PGROOT/sock"
export PATH="$PGBIN:$PATH"
[ -x "${PGBIN:-/nonexistent}/postgres" ] || { echo "PostgreSQL server binaries not found. Install postgresql-server or set PGBIN=/path/to/bin" >&2; }
psqlc() { "$PGBIN/psql" -h "$SOCK" -p "${DBPORT:-5432}" -X -q "$@" catalog; }

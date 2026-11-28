#!/usr/bin/env bash
# explain.sh NAME [search_path]  -> explain/NAME.txt (second run = warm)
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"; NAME=$1; export PGOPTIONS="-c search_path=${2:-public}"
psqlc -f "$SIS3_HOME/bench/explain_queries.sql" >/dev/null
psqlc -f "$SIS3_HOME/bench/explain_queries.sql" > "$SIS3_HOME/explain/$NAME.txt"

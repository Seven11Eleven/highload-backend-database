#!/usr/bin/env bash
# cold.sh NAME : restart primary + drop OS page cache (needs sudo), then run each EXPLAIN query ONCE (= cold)
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"; NAME=$1
"$SIS3_HOME/infra/cluster.sh" stop; sync
if [ "$(id -u)" = 0 ]; then echo 3 > /proc/sys/vm/drop_caches; else sudo -n sh -c 'echo 3 > /proc/sys/vm/drop_caches' 2>/dev/null || echo "WARN: cannot drop_caches (no sudo) -> 'cold' numbers are only cold for Postgres buffers" >&2; fi
"$SIS3_HOME/infra/cluster.sh" start
PGOPTIONS='-c search_path=public' psqlc -f "$SIS3_HOME/bench/explain_queries.sql" > "$SIS3_HOME/explain/cold_$NAME.txt"

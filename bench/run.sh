#!/usr/bin/env bash
# run.sh NAME MODE(closed|open) CLIENTS RATE DURATION  SCRIPT[@w] ...
# env: PGHOST PGPORT PGOPTIONS (search_path) PGB_EXTRA (e.g. -C) JOBS (pgbench threads, default 1) ROWS
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"
NAME=$1; MODE=$2; C=$3; RATE=$4; T=$5; shift 5
OUT=$SIS3_HOME/results/$NAME; rm -rf "$OUT"; mkdir -p "$OUT"
args=(); names=()
for s in "$@"; do f=${s%@*}; args+=(-f "$SIS3_HOME/bench/scripts/$f.sql@${s#*@}"); names+=("$f"); done
[ "$MODE" = open ] && R="-R $RATE" || R=""
J=$(( C < ${JOBS:-1} ? C : ${JOBS:-1} ))
printf '%s\n' "${names[@]}" > "$OUT/names.txt"
"$PGBIN/pgbench" -h "${PGHOST:-$SOCK}" -p "${PGPORT:-5432}" -n -M prepared -c "$C" -j "$J" -T "$T" $R $PGB_EXTRA \
  -D rows="$ROWS" -l --log-prefix="$OUT/lat" "${args[@]}" catalog > "$OUT/pgbench.out" 2>&1
python3 "$SIS3_HOME/bench/analyze.py" "$OUT" "$MODE" "$RATE"

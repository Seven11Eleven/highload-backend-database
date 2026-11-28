#!/usr/bin/env bash
# One command reproduces every number in REPORT.md.   ./run_all.sh            (~30 min, 1M rows)
#                                                      QUICK=1 ./run_all.sh    (~3 min smoke test, 30k rows, 3 s runs)
set -euo pipefail
[ -n "${QUICK:-}" ] && export ROWS=${ROWS:-30000}
cd "$(dirname "$0")"; source infra/env.sh
if [ -n "${QUICK:-}" ]; then t() { echo 3; }; else t() { echo "$1"; }; fi
MIX=$(cat bench/mix.txt)
READ="card@600 list_new_first@100 list_new_next@50 list_price_first@60 list_price_next@40 filter_first@100 filter_next@50"
B=bench; step() { echo; echo "=== $*"; }
RUN() { "$B/run.sh" "$@"; }
export PGOPTIONS="-c search_path=public"

step "cluster"; [ -d "$PGROOT/primary" ] || infra/cluster.sh init
infra/cluster.sh start; infra/cluster.sh createdb 2>/dev/null || true
mkdir -p results explain charts

step "load $ROWS rows (v0 = no secondary indexes)"
psqlc -f sql/v0_schema.sql -v rows=$ROWS -f sql/load.sql; psqlc -c 'VACUUM (ANALYZE) products'
psqlc -Atc "select 'table '||pg_size_pretty(pg_table_size('products'))||', indexes '||pg_size_pretty(pg_indexes_size('products'))" | tee results/sizes_v0.txt

step "v0"; $B/explain.sh v0 public; $B/iso.sh v0 public $(t 15)
RUN warm closed 4 0 $(t 8) $MIX >/dev/null; RUN v0_closed_c4 closed 4 0 $(t 30) $MIX; RUN v0_open_6tps open 4 6 $(t 40) $MIX

step "v1a: naive index (category_id)"
psqlc -f sql/v1a_naive_index.sql -c 'VACUUM ANALYZE products'
$B/explain.sh v1a public; $B/iso.sh v1a public $(t 12)
RUN warm closed 4 0 $(t 5) $MIX >/dev/null; RUN v1a_closed_c4 closed 4 0 $(t 25) $MIX; RUN v1a_open_100tps open 4 100 $(t 25) $MIX

step "v1b: SIS#1 covering partial indexes"
psqlc -f sql/v1b_indexes.sql 2>/dev/null
psqlc -Atc "select indexrelname||' '||pg_size_pretty(pg_relation_size(indexrelid)) from pg_stat_user_indexes where relname='products' order by 1" | tee results/sizes_v1b.txt
$B/explain.sh v1b public; $B/iso.sh v1b public $(t 12)
RUN warm closed 4 0 $(t 5) $MIX >/dev/null; RUN v1b_closed_c4 closed 4 0 $(t 25) $MIX
for r in 300 1500 3000; do RUN v1b_open_${r}tps open 4 $r $(t 25) $MIX; done

step "cursor vs OFFSET"
sed -i 's/random(0, 20) \* 20/random(0, 250) * 20/' $B/scripts/offset_page.sql
RUN v1b_offset_page closed 1 0 $(t 12) offset_page@1; RUN v1b_keyset_page closed 1 0 $(t 12) keyset_page@1

step "write cost vs number of indexes"
: > results/writecost.txt
for s in update_price update_desc; do $B/writecost.sh 3idx $s $(t 15) | tee -a results/writecost.txt; done
psqlc -c 'DROP INDEX idx_cat_new, idx_cat_price, idx_cat_brand_price'
for s in update_price update_desc; do $B/writecost.sh 0idx $s $(t 15) | tee -a results/writecost.txt; done
psqlc -f sql/v1b_indexes.sql 2>/dev/null

step "visibility map demo"; DIRTY_T=$(t 15) $B/vm_demo.sh

step "v2: HASH partitions by category_id"
psqlc -f sql/v2_partitioned.sql 2>/dev/null
$B/explain.sh v2 part; $B/iso.sh v2 part $(t 12)
export PGOPTIONS="-c search_path=part"
RUN warm closed 4 0 $(t 5) $MIX >/dev/null; RUN v2_closed_c4 closed 4 0 $(t 25) $MIX
for r in 1500 3000; do RUN v2_open_${r}tps open 4 $r $(t 25) $MIX; done
RUN v2_card_only closed 1 0 $(t 10) card@1
psqlc -c 'DROP SCHEMA part CASCADE' 2>/dev/null; export PGOPTIONS="-c search_path=public"

step "connection pooling (PgBouncer transaction mode)"
infra/cluster.sh pgb-start
export PGHOST=127.0.0.1
PGPORT=5432 RUN pool_direct_c300_max closed 300 0 $(t 25) $MIX; PGPORT=6432 RUN pool_pgb_c300_max closed 300 0 $(t 25) $MIX
PGPORT=5432 RUN pool_direct_c300_3000 open 300 3000 $(t 25) $MIX; PGPORT=6432 RUN pool_pgb_c300_3000 open 300 3000 $(t 25) $MIX
PGB_EXTRA=-C PGPORT=5432 RUN pool_direct_reconnect closed 8 0 $(t 20) $MIX; PGB_EXTRA=-C PGPORT=6432 RUN pool_pgb_reconnect closed 8 0 $(t 20) $MIX
for ps in 2 4 16; do infra/cluster.sh pgb-size $ps; PGPORT=6432 RUN pool_pgb_size${ps}_c300 closed 300 0 $(t 20) $MIX; done
infra/cluster.sh pgb-stop; unset PGHOST

step "read replica"
psqlc -c 'VACUUM products'; infra/cluster.sh replica-init; infra/cluster.sh replica-start; sleep 2
python3 $B/visibility_gap.py $([ -n "${QUICK:-}" ] && echo 50 || echo 500) results/replica_visibility_idle.json
for rep in r1 r2 r3; do sfx=""; [ $rep != r1 ] && sfx="_$rep"
  ( PGPORT=5432 RUN rep_A_reads_primary$sfx open 4 2400 $(t 25) $READ &
    PGPORT=5432 RUN rep_A_writes_primary$sfx open 2 600 $(t 25) update_price@1 &
    python3 $B/lag_sampler.py $(t 25) results/rep_A_lag$sfx.json & wait ); sleep 5
  ( PGPORT=5433 RUN rep_B_reads_replica$sfx open 4 2400 $(t 25) $READ &
    PGPORT=5432 RUN rep_B_writes_primary$sfx open 2 600 $(t 25) update_price@1 &
    python3 $B/lag_sampler.py $(t 25) results/rep_B_lag$sfx.json & wait ); sleep 5
done
infra/cluster.sh replica-stop

step "cold cache (restart + drop_caches): v1b, v1a, v0"
$B/cold.sh v1b
psqlc -c 'DROP INDEX idx_cat_new, idx_cat_price, idx_cat_brand_price'; psqlc -f sql/v1a_naive_index.sql -c 'VACUUM ANALYZE products'; $B/cold.sh v1a
psqlc -c 'DROP INDEX idx_naive_cat' -c 'ANALYZE products'; $B/cold.sh v0
psqlc -f sql/v1b_indexes.sql 2>/dev/null

step "tables + charts"
{ echo "# Test machine"; echo; lscpu | grep -E 'Model name|^CPU\(s\)'; free -h | head -2; "$PGBIN/postgres" --version; pgbench --version; pgbouncer --version | head -1; echo "ROWS=$ROWS JOBS=${JOBS:-1}"; } > results/MACHINE.txt
python3 $B/make_tables.py > /dev/null; python3 $B/charts.py
echo; echo "DONE. See results/TABLES.md, results/MACHINE.txt, charts/, explain/"

#!/usr/bin/env bash
# Index Only Scan vs visibility map: Heap Fetches before/after VACUUM  -> explain/v1b_visibility_map.txt
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"; export PGOPTIONS="-c search_path=public"
Q="EXPLAIN (ANALYZE, BUFFERS, COSTS OFF) SELECT id,title,price_amount,brand_id,main_image FROM products WHERE status='ACTIVE' AND category_id=3 AND (price_amount,id) > (1,1) ORDER BY price_amount, id LIMIT 2000"
{ psqlc -qc 'VACUUM products'; echo "### after VACUUM (visibility map clean)"; psqlc -Atc "$Q" | grep -E 'Heap Fetches|Index Only|Execution'
  psqlc -c 'ALTER SYSTEM SET autovacuum=off' -c 'select pg_reload_conf()' >/dev/null
  "$SIS3_HOME/bench/run.sh" dirty closed 4 0 ${DIRTY_T:-15} update_price@1 >/dev/null
  echo; echo "### after updates, before VACUUM"; psqlc -Atc "$Q" | grep -E 'Heap Fetches|Index Only|Execution'
  psqlc -qc 'VACUUM products'; echo; echo "### after VACUUM"; psqlc -Atc "$Q" | grep -E 'Heap Fetches|Index Only|Execution'
  psqlc -c 'ALTER SYSTEM RESET autovacuum' -c 'select pg_reload_conf()' >/dev/null
} | tee "$SIS3_HOME/explain/v1b_visibility_map.txt"

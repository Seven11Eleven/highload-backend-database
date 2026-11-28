#!/usr/bin/env bash
# iso.sh VERSION [search_path] [seconds]: one client, one query type at a time => pure service-time p50/p95/p99
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"; V=$1; export PGOPTIONS="-c search_path=${2:-public}"; T=${3:-12}
for s in card list_new_first list_price_first filter_first filter_next update_price; do
  "$SIS3_HOME/bench/run.sh" ${V}_iso_$s closed 1 0 $T ${s}@1
done

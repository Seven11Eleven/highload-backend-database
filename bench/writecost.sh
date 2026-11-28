#!/usr/bin/env bash
# writecost.sh LABEL SCRIPT [seconds]: tps/p99, WAL bytes per update, HOT share
source "$(dirname "${BASH_SOURCE[0]}")/../infra/env.sh"; L=$1; S=$2; T=${3:-15}
q() { psqlc -Atc "$1"; }
stat() { q "select n_tup_upd||','||n_tup_hot_upd from pg_stat_user_tables where relname='products'"; }
sleep 1; w0=$(q "select pg_current_wal_lsn()"); u0=$(stat)
"$SIS3_HOME/bench/run.sh" wc_${L}_$S closed 1 0 $T ${S}@1 >/dev/null
sleep 1.5; w1=$(q "select pg_current_wal_lsn()"); u1=$(stat); bytes=$(q "select pg_wal_lsn_diff('$w1','$w0')")
python3 - "$L" "$S" "$bytes" "$u0" "$u1" "$SIS3_HOME" <<'PY'
import sys,json
L,S,b,u0,u1,H=sys.argv[1:]; a=[int(x) for x in u0.split(',')]; c=[int(x) for x in u1.split(',')]
upd=c[0]-a[0]; hot=c[1]-a[1]; r=json.load(open(f'{H}/results/wc_{L}_{S}/summary.json'))['all']
print(f"{L:10s} {S:13s} updates={upd:6d} hot%={100*hot/max(upd,1):5.1f} WAL/update={float(b)/max(upd,1):7.0f} B  p50={r['p50']:.3f} p99={r['p99']:.3f} ms")
PY

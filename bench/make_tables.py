import json, os, re
import os; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','results')
def S(n): return json.load(open(f'{R}/{n}/summary.json'))
def f(x): return '–' if x is None else (f'{x:.3g}' if x<10 else f'{x:.0f}') if isinstance(x,(int,float)) else x
out=[]
# 1. per-query isolated (one client)
qs=['card','list_new_first','list_price_first','filter_first','filter_next','update_price']
out.append('## T1. Per query, 1 client, warm (p50 / p95 / p99, ms; TPS)\n')
out.append('| query | v0 | v1a naive idx | v1b SIS#1 idx | v2 hash-partitioned |\n|---|---|---|---|---|')
for q in qs:
    row=[q]
    for v in ['v0','v1a','v1b','v2']:
        a=S(f'{v}_iso_{q}'); x=a['all']; row.append(f"{f(x['p50'])} / {f(x['p95'])} / {f(x['p99'])} ({a['tps']:.0f} TPS)")
    out.append('| '+' | '.join(row)+' |')
# 2. mix
out.append('\n## T2. Whole SIS#1 mix (60% card, 25% list, 15% filter, 0.2% write), 4 clients\n')
out.append('| version | closed loop: max TPS | p95 / p99 ms | open loop 1500 TPS: p95 / p99 | open 3000 TPS: p95 / p99 |\n|---|---|---|---|---|')
def op(n):
    try: x=S(n); return f"{f(x['all']['p95'])} / {f(x['all']['p99'])}" + ('' if x['tps'] and x['tps']>0.97*float(x['rate']) else ' (not sustained)')
    except Exception: return '–'
for v,lab in [('v0','v0 baseline'),('v1a','v1a naive index'),('v1b','v1b SIS#1 indexes'),('v2','v2 partitioned')]:
    c=S(f'{v}_closed_c4'); out.append(f"| {lab} | {c['tps']:.0f} | {f(c['all']['p95'])} / {f(c['all']['p99'])} | {op(v+'_open_1500tps') if v in('v1b','v2') else 'not sustained'} | {op(v+'_open_3000tps') if v in('v1b','v2') else 'not sustained'} |")
# 3. pooling
out.append('\n## T3. Connection pooling (v1b, full mix)\n')
out.append('| scenario | direct: TPS / p95 / p99 | PgBouncer (pool 8): TPS / p95 / p99 |\n|---|---|---|')
def r(n):
    x=S(n); return f"{x['tps']:.0f} / {f(x['all']['p95'])} / {f(x['all']['p99'])}"
out.append(f"| 300 clients, closed loop | {r('pool_direct_c300_max')} | {r('pool_pgb_c300_max')} |")
out.append(f"| 300 clients, open loop 3000 TPS | {r('pool_direct_c300_3000')} | {r('pool_pgb_c300_3000')} |")
out.append(f"| new connection per transaction (8 clients) | {r('pool_direct_reconnect')} | {r('pool_pgb_reconnect')} |")
out.append('\nPool size sweep (PgBouncer, 300 clients, closed loop): '+'; '.join(f"pool {p}: {S(f'pool_pgb_size{p}_c300')['tps']:.0f} TPS, p99 {f(S(f'pool_pgb_size{p}_c300')['all']['p99'])} ms" for p in (2,4,16))+f"; pool 8: {S('pool_pgb_c300_max')['tps']:.0f} TPS, p99 {f(S('pool_pgb_c300_max')['all']['p99'])} ms")
# 4. replica
out.append('\n## T4. Read replica: reads 2400 TPS + writes 600 TPS (open loop), 1 vCPU shared by everything\n')
out.append('| run | reads p50 / p95 / p99 | writes p50 / p95 / p99 |\n|---|---|---|')
for lab,rn,wn in [('A r1 all on primary (outlier, see text)','rep_A_reads_primary','rep_A_writes_primary'),('B r1 reads on replica','rep_B_reads_replica','rep_B_writes_primary'),
                  ('A r2 all on primary','rep_A_reads_primary_r2','rep_A_writes_primary_r2'),('B r2 reads on replica','rep_B_reads_replica_r2','rep_B_writes_primary_r2'),
                  ('A r3 all on primary','rep_A_reads_primary_r3','rep_A_writes_primary_r3'),('B r3 reads on replica','rep_B_reads_replica_r3','rep_B_writes_primary_r3')]:
    a=S(rn)['all']; b=S(wn)['all']; out.append(f"| {lab} | {f(a['p50'])} / {f(a['p95'])} / {f(a['p99'])} | {f(b['p50'])} / {f(b['p95'])} / {f(b['p99'])} |")
for n in ['rep_A_lag_r2','rep_B_lag_r2','rep_A_lag_r3','rep_B_lag_r3']:
    p=f'{R}/{n}.json'
    if os.path.exists(p): j=json.load(open(p)); out.append(f"\n{n}: replay_lag p50 {j['lag_ms_p50']:.2f} ms, p99 {j['lag_ms_p99']:.1f} ms; bytes behind p50 {j['bytes_p50']:.0f}, max {j['bytes_max']:.0f}")
j=json.load(open(f'{R}/replica_visibility_idle.json')); out.append(f"\nIdle commit->visible on replica (500 samples): p50 {j['p50_ms']:.1f}, p95 {j['p95_ms']:.1f}, p99 {j['p99_ms']:.1f} ms")
# 5. offset vs keyset, writecost
o=S('v1b_offset_page'); k=S('v1b_keyset_page')
out.append(f"\n## T5. OFFSET (up to 5000 rows deep) vs keyset, v1b\n\n| | TPS | p50 / p95 / p99 ms |\n|---|---|---|\n| OFFSET | {o['tps']:.0f} | {f(o['all']['p50'])} / {f(o['all']['p95'])} / {f(o['all']['p99'])} |\n| keyset | {k['tps']:.0f} | {f(k['all']['p50'])} / {f(k['all']['p95'])} / {f(k['all']['p99'])} |")
out.append('\n## T6. Write cost of indexes (1 client, 15 s)\n\n```\n'+open(f'{R}/writecost.txt').read()+'```')
open(f'{R}/TABLES.md','w').write('\n'.join(out)); print('\n'.join(out))

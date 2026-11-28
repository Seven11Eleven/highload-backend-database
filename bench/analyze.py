import sys, glob, json, math
out, mode, rate = sys.argv[1], sys.argv[2], sys.argv[3]
names = open(out+'/names.txt').read().split()
lat = {n: [] for n in names}; allv = []
for f in glob.glob(out+'/lat*'):
    for line in open(f):
        p = line.split()
        if len(p) < 6: continue
        t = int(p[2]); s = int(p[3])
        if mode == 'open' and len(p) >= 7: t += int(p[6])      # response latency = service + schedule lag
        lat[names[s]].append(t/1000.0); allv.append(t/1000.0)
def pct(a, q):
    if not a: return None
    a = sorted(a); return a[min(len(a)-1, math.ceil(q*len(a))-1)]
def stat(a): return {'n': len(a), 'p50': pct(a,.5), 'p95': pct(a,.95), 'p99': pct(a,.99)}
txt = open(out+'/pgbench.out').read()
tps = None; fail = 0
for l in txt.splitlines():
    if l.startswith('tps =') and 'without initial' in l: tps = float(l.split()[2])
    if 'number of failed' in l: fail = l
    if l.startswith('tps =') and tps is None: tps = float(l.split()[2])
if tps is None and allv: tps = None
res = {'mode': mode, 'rate': rate, 'tps': tps, 'all': stat(allv), 'per_script': {n: stat(v) for n, v in lat.items() if v}}
json.dump(res, open(out+'/summary.json','w'), indent=1)
a = res['all']; print(f"{out.split('/')[-1]:34s} tps={tps}  n={a['n']}  p50={a['p50']:.2f} p95={a['p95']:.2f} p99={a['p99']:.2f} ms" if a['n'] else 'no data')

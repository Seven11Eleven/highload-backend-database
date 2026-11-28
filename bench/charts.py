import os, json, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt, numpy as np
import os; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','results'); S=lambda n: json.load(open(f'{R}/{n}/summary.json'))
V=['v0','v1a','v1b','v2']; L=['v0 no idx','v1a naive idx','v1b SIS#1 idx','v2 +partitions']; C=['#b5473a','#d99a3d','#2f7d5b','#5b7fa6']
qs=['card','list_new_first','list_price_first','filter_first']
fig,ax=plt.subplots(figsize=(9,4.5)); w=.2
for i,v in enumerate(V): ax.bar(np.arange(4)+i*w,[S(f'{v}_iso_{q}')['all']['p99'] for q in qs],w,label=L[i],color=C[i])
ax.set_yscale('log'); ax.set_xticks(np.arange(4)+1.5*w); ax.set_xticklabels(qs); ax.set_ylabel('p99, ms (log)'); ax.axhline(80,ls='--',c='k',lw=1); ax.text(3.2,95,'SLO 80 ms',ha='right',fontsize=8)
ax.set_title('Per-query p99, 1 client, warm cache (1M rows)'); ax.legend(fontsize=8); plt.tight_layout(); plt.savefig(os.path.join(R,'..','charts')+'/p99_per_query.png',dpi=130)
fig,ax=plt.subplots(figsize=(7,4)); t=[S(f'{v}_closed_c4')['tps'] for v in V]
ax.bar(L,t,color=C); ax.set_yscale('log'); ax.set_ylabel('max TPS, SIS#1 mix (log)'); ax.axhline(1500,ls='--',c='k',lw=1); ax.text(3.4,1700,'DB load after cache: 1500',ha='right',fontsize=8)
for i,x in enumerate(t): ax.text(i,x*1.1,f'{x:.0f}',ha='center',fontsize=9)
plt.xticks(fontsize=8); ax.set_title('Throughput of the whole mix'); plt.tight_layout(); plt.savefig(os.path.join(R,'..','charts')+'/mix_tps.png',dpi=130)
fig,ax=plt.subplots(1,2,figsize=(9,4)); names=['300 cl. closed','300 cl. 3000 TPS open','reconnect/txn']
d=['pool_direct_c300_max','pool_direct_c300_3000','pool_direct_reconnect']; p=['pool_pgb_c300_max','pool_pgb_c300_3000','pool_pgb_reconnect']
for a,key,t_ in zip(ax,['p99','tps'],['p99, ms (log)','TPS']):
    g=lambda n: S(n)['all']['p99'] if key=='p99' else S(n)['tps']
    a.bar(np.arange(3)-.2,[g(n) for n in d],.4,label='direct',color='#b5473a'); a.bar(np.arange(3)+.2,[g(n) for n in p],.4,label='PgBouncer pool 8',color='#2f7d5b')
    a.set_xticks(range(3)); a.set_xticklabels(names,fontsize=7); a.set_ylabel(t_); a.set_yscale('log' if key=='p99' else 'linear'); a.legend(fontsize=8)
plt.suptitle('Connection pooling (v1b)'); plt.tight_layout(); plt.savefig(os.path.join(R,'..','charts')+'/pooling.png',dpi=130)

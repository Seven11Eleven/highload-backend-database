# commit on primary -> how long until the replica returns the new row version? (read-your-writes gap)
import psycopg2, time, json, sys
n=int(sys.argv[1]); out=sys.argv[2]
import os,getpass; U=getpass.getuser(); p=psycopg2.connect(host=os.environ['SOCK'],port=5432,user=U,dbname='catalog'); p.autocommit=True
r=psycopg2.connect(host=os.environ['SOCK'],port=5433,user=U,dbname='catalog'); r.autocommit=True
pc,rc=p.cursor(),r.cursor(); gaps=[]
for _ in range(n):
    t0=time.perf_counter()
    pc.execute("UPDATE products SET version=version+1 WHERE id=7 RETURNING version"); v=pc.fetchone()[0]
    while True:
        rc.execute("SELECT version FROM products WHERE id=7"); 
        if rc.fetchone()[0]>=v: break
    gaps.append((time.perf_counter()-t0)*1000); time.sleep(0.01)
g=sorted(gaps); q=lambda p:g[min(len(g)-1,int(p*len(g)))]
json.dump({'n':n,'p50_ms':q(.5),'p95_ms':q(.95),'p99_ms':q(.99),'max_ms':g[-1]},open(out,'w'),indent=1)
print(open(out).read())

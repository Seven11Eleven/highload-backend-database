# samples pg_stat_replication every 0.25 s for N seconds -> JSON (replay_lag ms, bytes behind)
import psycopg2, time, json, sys
dur=float(sys.argv[1]); out=sys.argv[2]
import os,getpass; c=psycopg2.connect(host=os.environ['SOCK'],port=5432,user=getpass.getuser(),dbname='catalog'); c.autocommit=True; cur=c.cursor()
rows=[]; end=time.time()+dur
while time.time()<end:
    cur.execute("select extract(epoch from replay_lag)*1000, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) from pg_stat_replication")
    r=cur.fetchone()
    if r and r[0] is not None: rows.append((float(r[0]), float(r[1])))
    time.sleep(0.25)
lag=sorted(x[0] for x in rows); by=sorted(x[1] for x in rows)
q=lambda a,p: a[min(len(a)-1,int(p*len(a)))] if a else None
json.dump({'samples':len(rows),'lag_ms_p50':q(lag,.5),'lag_ms_p99':q(lag,.99),'lag_ms_max':max(lag) if lag else None,'bytes_p50':q(by,.5),'bytes_max':max(by) if by else None},open(out,'w'),indent=1)

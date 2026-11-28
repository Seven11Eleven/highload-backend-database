#!/usr/bin/env bash
# cluster.sh init|start|stop|createdb|replica-init|replica-start|replica-stop|pgb-start|pgb-stop|pgb-size N
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
P=$PGROOT/primary; R=$PGROOT/replica; ME=$(id -un)
case $1 in
 init) mkdir -p "$SOCK"; "$PGBIN/initdb" -D "$P" -E UTF8 --data-checksums >/dev/null
       cat "$SIS3_HOME/infra/postgresql.sis3.conf" >> "$P/postgresql.conf"
       echo "unix_socket_directories = '$SOCK'" >> "$P/postgresql.conf"
       echo "host replication all 127.0.0.1/32 trust" >> "$P/pg_hba.conf" ;;
 start) "$PGBIN/pg_ctl" -D "$P" -l "$P/log.txt" -w start >/dev/null ;;
 stop)  "$PGBIN/pg_ctl" -D "$P" -m fast stop >/dev/null ;;
 createdb) "$PGBIN/createdb" -h "$SOCK" catalog; psqlc -c 'create extension if not exists pg_stat_statements' ;;
 replica-init) rm -rf "$R"; "$PGBIN/pg_basebackup" -h 127.0.0.1 -p 5432 -D "$R" -R -X stream -c fast
       echo "port = 5433" >> "$R/postgresql.auto.conf" ;;
 replica-start) "$PGBIN/pg_ctl" -D "$R" -o "-c port=5433" -l "$R/log.txt" -w start >/dev/null ;;
 replica-stop)  "$PGBIN/pg_ctl" -D "$R" -m fast stop >/dev/null ;;
 pgb-start) sed "s#@PGROOT@#$PGROOT#g" "$SIS3_HOME/infra/pgbouncer.ini.in" > "$PGROOT/pgbouncer.ini"
       echo "\"$ME\" \"\"" > "$PGROOT/userlist.txt"; pgbouncer -d "$PGROOT/pgbouncer.ini"; sleep 1 ;;
 pgb-stop) kill "$(cat "$PGROOT/pgbouncer.pid")" 2>/dev/null; sleep 1 ;;
 pgb-size) sed -i "s/^default_pool_size.*/default_pool_size = $2/" "$PGROOT/pgbouncer.ini"; kill -HUP "$(cat "$PGROOT/pgbouncer.pid")"; sleep 1 ;;
esac

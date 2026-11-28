## T1. Per query, 1 client, warm (p50 / p95 / p99, ms; TPS)

| query | v0 | v1a naive idx | v1b SIS#1 idx | v2 hash-partitioned |
|---|---|---|---|---|
| card | 0.019 / 0.037 / 0.061 (41221 TPS) | 0.019 / 0.038 / 0.061 (41140 TPS) | 0.018 / 0.035 / 0.058 (43392 TPS) | 0.083 / 0.152 / 0.203 (10160 TPS) |
| list_new_first | 0.362 / 1.77 / 2.88 (1697 TPS) | 0.36 / 1.74 / 2.84 (1732 TPS) | 0.022 / 0.038 / 0.058 (39227 TPS) | 0.026 / 0.048 / 0.076 (31361 TPS) |
| list_price_first | 474 / 540 / 541 (2 TPS) | 27 / 118 / 158 (22 TPS) | 0.021 / 0.037 / 0.056 (39865 TPS) | 0.026 / 0.045 / 0.066 (33042 TPS) |
| filter_first | 502 / 582 / 599 (2 TPS) | 27 / 102 / 110 (26 TPS) | 0.025 / 0.043 / 0.061 (35638 TPS) | 0.099 / 0.196 / 0.253 (8477 TPS) |
| filter_next | 507 / 584 / 589 (2 TPS) | 32 / 105 / 132 (23 TPS) | 0.024 / 0.043 / 0.062 (37620 TPS) | 0.107 / 0.185 / 0.245 (8214 TPS) |
| update_price | 0.352 / 0.581 / 0.942 (2656 TPS) | 0.33 / 0.547 / 0.876 (2838 TPS) | 0.333 / 0.554 / 0.918 (2762 TPS) | 0.45 / 0.739 / 1.18 (2020 TPS) |

## T2. Whole SIS#1 mix (60% card, 25% list, 15% filter, 0.2% write), 4 clients

| version | closed loop: max TPS | p95 / p99 ms | open loop 1500 TPS: p95 / p99 | open 3000 TPS: p95 / p99 |
|---|---|---|---|---|
| v0 baseline | 10 | 1584 / 1951 | not sustained | not sustained |
| v1a naive index | 93 | 312 / 462 | not sustained | not sustained |
| v1b SIS#1 indexes | 28358 | 0.24 / 0.367 | 0.587 / 1.27 | 0.574 / 0.899 |
| v2 partitioned | 8345 | 0.986 / 1.47 | 1.13 / 4.04 | 1.74 / 6.08 |

## T3. Connection pooling (v1b, full mix)

| scenario | direct: TPS / p95 / p99 | PgBouncer (pool 8): TPS / p95 / p99 |
|---|---|---|
| 300 clients, closed loop | 6666 / 50 / 77 | 12570 / 35 / 45 |
| 300 clients, open loop 3000 TPS | 2935 / 129 / 632 | 3015 / 1.06 / 2.38 |
| new connection per transaction (8 clients) | 210 / 35 / 43 | 3915 / 2.71 / 4.01 |

Pool size sweep (PgBouncer, 300 clients, closed loop): pool 2: 14025 TPS, p99 43 ms; pool 4: 14185 TPS, p99 43 ms; pool 16: 12609 TPS, p99 46 ms; pool 8: 12570 TPS, p99 45 ms

## T4. Read replica: reads 2400 TPS + writes 600 TPS (open loop), 1 vCPU shared by everything

| run | reads p50 / p95 / p99 | writes p50 / p95 / p99 |
|---|---|---|
| A r1 all on primary (outlier, see text) | 0.526 / 3.73 / 6.53 | 8419 / 9750 / 9828 |
| B r1 reads on replica | 0.785 / 3.09 / 5.17 | 108 / 1078 / 1111 |
| A r2 all on primary | 0.518 / 2.33 / 4.3 | 4.57 / 109 / 269 |
| B r2 reads on replica | 0.551 / 2.49 / 17 | 3.13 / 195 / 460 |
| A r3 all on primary | 0.455 / 1.93 / 4.11 | 2.17 / 92 / 347 |
| B r3 reads on replica | 0.598 / 2.63 / 18 | 2.91 / 146 / 272 |

rep_A_lag_r2: replay_lag p50 1.00 ms, p99 24.5 ms; bytes behind p50 4824, max 28056

rep_B_lag_r2: replay_lag p50 0.94 ms, p99 25.5 ms; bytes behind p50 2472, max 17824

rep_A_lag_r3: replay_lag p50 0.74 ms, p99 27.3 ms; bytes behind p50 2656, max 17872

rep_B_lag_r3: replay_lag p50 0.79 ms, p99 11.6 ms; bytes behind p50 2472, max 15024

Idle commit->visible on replica (500 samples): p50 2.3, p95 3.6, p99 5.1 ms

## T5. OFFSET (up to 5000 rows deep) vs keyset, v1b

| | TPS | p50 / p95 / p99 ms |
|---|---|---|
| OFFSET | 772 | 1.24 / 2.6 / 3.44 |
| keyset | 24913 | 0.036 / 0.059 / 0.086 |

## T6. Write cost of indexes (1 client, 15 s)

```
3idx       update_price  updates= 35803 hot%=  0.0 WAL/update=   1771 B  p50=0.363 p99=1.075 ms
3idx       update_desc   updates= 36241 hot%= 49.8 WAL/update=   1524 B  p50=0.352 p99=1.173 ms
0idx       update_price  updates= 40540 hot%= 62.5 WAL/update=    779 B  p50=0.312 p99=1.189 ms
0idx       update_desc   updates= 41298 hot%= 73.1 WAL/update=   1010 B  p50=0.316 p99=0.928 ms
```
## T1. Per query, 1 client, warm (p50 / p95 / p99, ms; TPS)

| query | v0 | v1a naive idx | v1b SIS#1 idx | v2 hash-partitioned |
|---|---|---|---|---|
| card | 0.02 / 0.031 / 0.044 (21157 TPS) | 0.02 / 0.029 / 0.041 (37563 TPS) | 0.02 / 0.029 / 0.04 (34428 TPS) | 0.063 / 0.087 / 0.122 (9856 TPS) |
| list_new_first | 0.232 / 0.985 / 1.4 (2886 TPS) | 0.236 / 1.04 / 1.5 (2772 TPS) | 0.021 / 0.027 / 0.039 (43705 TPS) | 0.025 / 0.031 / 0.044 (37353 TPS) |
| list_price_first | 112 / 121 / 135 (9 TPS) | 21 / 80 / 91 (30 TPS) | 0.021 / 0.027 / 0.038 (44206 TPS) | 0.025 / 0.032 / 0.045 (36618 TPS) |
| filter_first | 123 / 147 / 159 (8 TPS) | 18 / 72 / 76 (37 TPS) | 0.024 / 0.032 / 0.044 (39415 TPS) | 0.086 / 0.108 / 0.131 (11112 TPS) |
| filter_next | 115 / 121 / 131 (9 TPS) | 17 / 70 / 75 (37 TPS) | 0.022 / 0.031 / 0.042 (41735 TPS) | 0.094 / 0.116 / 0.141 (10255 TPS) |
| update_price | 2.35 / 2.85 / 31 (330 TPS) | 2.48 / 3.75 / 30 (330 TPS) | 2.4 / 2.85 / 31 (309 TPS) | 2.42 / 3.11 / 26 (239 TPS) |

## T2. Whole SIS#1 mix (60% card, 25% list, 15% filter, 0.2% write), 4 clients

| version | closed loop: max TPS | p95 / p99 ms | open loop 1500 TPS: p95 / p99 | open 3000 TPS: p95 / p99 |
|---|---|---|---|---|
| v0 baseline | 96 | 180 / 228 | not sustained | not sustained |
| v1a naive index | 457 | 73 / 86 | not sustained | not sustained |
| v1b SIS#1 indexes | 41611 | 0.044 / 0.058 | 0.323 / 0.44 | 0.287 / 411 |
| v2 partitioned | 9664 | 0.151 / 0.229 | 0.406 / 0.57 | 0.358 / 1.32 |

## T3. Connection pooling (v1b, full mix)

| scenario | direct: TPS / p95 / p99 | PgBouncer (pool 8): TPS / p95 / p99 |
|---|---|---|
| 300 clients, closed loop | 47082 / 4.68 / 13 | 39826 / 9.22 / 19 |
| 300 clients, open loop 3000 TPS | 3000 / 0.411 / 3.21 | 2980 / 0.342 / 0.409 |
| new connection per transaction (8 clients) | 546 / 13 / 14 | 5480 / 1.35 / 1.67 |

Pool size sweep (PgBouncer, 300 clients, closed loop): pool 2: 27470 TPS, p99 57 ms; pool 4: 31733 TPS, p99 36 ms; pool 16: 40204 TPS, p99 17 ms; pool 8: 39826 TPS, p99 19 ms

## T4. Read replica: reads 2400 TPS + writes 600 TPS (open loop), 1 vCPU shared by everything

| run | reads p50 / p95 / p99 | writes p50 / p95 / p99 |
|---|---|---|
| A r1 all on primary (outlier, see text) | 0.183 / 0.293 / 156 | 21424 / 36923 / 37638 |
| B r1 reads on replica | 0.187 / 0.285 / 0.34 | 17963 / 34306 / 35150 |
| A r2 all on primary | 0.19 / 444 / 1168 | 17438 / 37044 / 38017 |
| B r2 reads on replica | 70 / 4993 / 6262 | 10871 / 31096 / 43571 |
| A r3 all on primary | 0.206 / 1079 / 1724 | 17732 / 42114 / 42810 |
| B r3 reads on replica | 81 / 3658 / 4934 | 16885 / 36416 / 43769 |

rep_A_lag_r2: replay_lag p50 11.33 ms, p99 1115.6 ms; bytes behind p50 26104, max 53376

rep_B_lag_r2: replay_lag p50 70.84 ms, p99 2196.1 ms; bytes behind p50 24432, max 44016

rep_A_lag_r3: replay_lag p50 19.63 ms, p99 1415.9 ms; bytes behind p50 22544, max 44392

rep_B_lag_r3: replay_lag p50 75.32 ms, p99 2219.8 ms; bytes behind p50 16240, max 36000

Idle commit->visible on replica (500 samples): p50 6.9, p95 10.0, p99 132.7 ms

## T5. OFFSET (up to 5000 rows deep) vs keyset, v1b

| | TPS | p50 / p95 / p99 ms |
|---|---|---|
| OFFSET | 2205 | 0.436 / 0.925 / 1.05 |
| keyset | 33910 | 0.028 / 0.037 / 0.05 |

## T6. Write cost of indexes (1 client, 15 s)

```
3idx       update_price  updates=  4781 hot%=  0.0 WAL/update=   1667 B  p50=2.353 p99=27.432 ms
3idx       update_desc   updates=  4694 hot%= 10.3 WAL/update=   1623 B  p50=2.281 p99=29.021 ms
0idx       update_price  updates=  4870 hot%= 14.3 WAL/update=   1071 B  p50=2.375 p99=31.487 ms
0idx       update_desc   updates=  4658 hot%= 18.0 WAL/update=   1122 B  p50=2.407 p99=32.507 ms
```
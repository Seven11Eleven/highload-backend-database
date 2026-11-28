# SIS #3 — DB tuning (product catalog, PostgreSQL 16)

Отчёт: **REPORT.md**. Код: `sql/`, `bench/`, `infra/`. Запуск всего одной командой: `./run_all.sh`.

## Требования (Linux, обычный пользователь, root не нужен)
```bash
sudo apt install postgresql postgresql-contrib pgbouncer python3-matplotlib python3-psycopg2
# >= 10 ГБ свободного места, ~30-40 минут. Во время прогона не нагружайте машину.
```
Postgres поднимается в `./.pg` (свой кластер, порты 5432/5433, пул 6432). Порты должны быть свободны: `sudo systemctl stop postgresql`.
Для холодных замеров нужен sudo (сброс page cache); без него будет предупреждение, остальное работает.

## Запуск
```bash
./run_all.sh                 # полный прогон, 1M строк
QUICK=1 ./run_all.sh         # быстрая проверка (30k строк, 3 с на замер)
JOBS=2 ./run_all.sh          # если много ядер: потоки pgbench (по умолчанию 1)
```
Итог: `results/TABLES.md`, `results/MACHINE.txt`, `charts/`, `explain/`.

## Эталонный прогон
`reference_sandbox_run/` — мои результаты на 1 vCPU / 3 ГБ (по ним написан REPORT.md). Ваш прогон даст другие абсолютные цифры.

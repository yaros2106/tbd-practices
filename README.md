# Практики по технологиям Big Data

Датасет Brazilian E-Commerce Public Dataset by Olist, PostgreSQL в Docker,
дашборд в Metabase.

```bash
docker compose up -d
python3 prepare_dataset.py
```

SQL-скрипты из папки `sql/` выполняются по порядку в DBeaver.
Postgres: `localhost:5432`, база `bigdata`, пользователь `postgres`, пароль
`student`. Metabase: `http://localhost:3000`, та же база, хост `db`.

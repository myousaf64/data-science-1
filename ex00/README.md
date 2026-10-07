# Exercise 00: show me your DB

Same answer as module 00, exercise 01: pgAdmin, started from compose so
a fresh clone needs no install.

```sh
docker compose -f ../data-science-0/ex00/docker-compose.yml up -d
docker compose -f ../data-science-0/ex01/docker-compose.yml up -d
```

Then open <http://localhost:8080>.

| Field | Value |
|---|---|
| Host | `postgres` |
| Port | `5432` |
| Database | `piscineds` |
| User | `myousaf` |
| Password | `mysecretpassword` |

## Search by record ID

```sql
SELECT * FROM customers WHERE product_id = 5712790 LIMIT 20;
SELECT * FROM customers WHERE user_id = 555934765 ORDER BY event_time;
```

In the tree, **Tables > customers > View/Edit Data > Filtered Rows**
takes the same condition without writing SQL.

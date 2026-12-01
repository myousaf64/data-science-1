# Business intelligence platform (module 1)

A data warehouse step: monthly sales tables joined into one clean customer table.

## Technical details

42 Abu Dhabi, Data Science Piscine, module 1: data warehouse.

| Exercise | Path | What it does |
|---|---|---|
| ex00 | `ex00/README.md` | Show the database and search by record ID |
| ex01 | `ex01/customers_table.sql` | Join every monthly table into `customers`. New months need no code change |
| ex02 | `ex02/remove_duplicates.sql` | Remove the duplicate rows |
| ex03 | `ex03/fusion.sql` | Merge `items` into `customers` and lose no data |

Stack: PostgreSQL, SQL. This module needs the database of [data-science-0](https://github.com/myousaf64/data-science-0).

```sh
psql -U myousaf -d piscineds -h localhost -W -f ex01/customers_table.sql
```

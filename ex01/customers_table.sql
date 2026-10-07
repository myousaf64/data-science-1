-- Exercise 01: join every monthly table into one "customers" table.
--
-- The monthly tables are found at run time, so a new month needs no
-- edit here: load it with the script of module 00 exercise 03, then
-- run this file again.
--
--   psql -U myousaf -d piscineds -h localhost -W -f ex01/customers_table.sql

DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    event_time   TIMESTAMP      NOT NULL,
    event_type   VARCHAR(32)    NOT NULL,
    product_id   INTEGER        NOT NULL,
    price        NUMERIC(10, 2) NOT NULL,
    user_id      BIGINT         NOT NULL,
    user_session UUID
);

DO $$
DECLARE
    monthly_table text;
BEGIN
    FOR monthly_table IN
        SELECT table_name
        FROM information_schema.tables
        WHERE table_schema = 'public'
          AND table_name LIKE 'data\_202%'
        ORDER BY table_name
    LOOP
        RAISE NOTICE 'appending %', monthly_table;
        EXECUTE format(
            'INSERT INTO customers
                 (event_time, event_type, product_id, price,
                  user_id, user_session)
             SELECT event_time, event_type, product_id, price,
                    user_id, user_session
             FROM %I',
            monthly_table
        );
    END LOOP;
END $$;

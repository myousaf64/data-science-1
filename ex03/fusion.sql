-- Exercise 03: merge the "items" table into the "customers" table.
--
-- Nothing may be lost. Two things are at stake:
--
--   1. No customer row may disappear. A product missing from "items"
--      must still keep its event, so the join is a LEFT JOIN.
--   2. No customer row may be invented. "items" holds 109579 rows for
--      54043 products, so a direct join would multiply events. The
--      products are collapsed to one row each first.
--
-- 1617 products carry more than one category_id and 24 carry more than
-- one brand. mode() keeps the most frequent value and skips the empty
-- ones, so each product keeps its best known value. The alternative,
-- joining every variant, would duplicate real purchases: that loses
-- more than it saves.
--
--   psql -U myousaf -d piscineds -h localhost -W -f ex03/fusion.sql

SET work_mem = '512MB';

DROP TABLE IF EXISTS customers_fused;

CREATE TABLE customers_fused AS
WITH items_unique AS (
    SELECT product_id,
           mode() WITHIN GROUP (ORDER BY category_id)   AS category_id,
           mode() WITHIN GROUP (ORDER BY category_code) AS category_code,
           mode() WITHIN GROUP (ORDER BY brand)         AS brand
    FROM items
    GROUP BY product_id
)
SELECT c.event_time,
       c.event_type,
       c.product_id,
       c.price,
       c.user_id,
       c.user_session,
       i.category_id,
       i.category_code,
       i.brand
FROM customers AS c
LEFT JOIN items_unique AS i USING (product_id);

DROP TABLE customers;
ALTER TABLE customers_fused RENAME TO customers;

-- The warehouse is finished here, so index what the analysts of the
-- next module read: the event type, the date, the user and the product.
CREATE INDEX customers_event_type_idx ON customers (event_type);
CREATE INDEX customers_event_time_idx ON customers (event_time);
CREATE INDEX customers_user_id_idx    ON customers (user_id);
CREATE INDEX customers_product_id_idx ON customers (product_id);

VACUUM (ANALYZE) customers;

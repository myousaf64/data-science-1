-- Exercise 02: remove the duplicate rows of the "customers" table.
--
-- Two kinds of duplicates have to go:
--
--   1. Rows identical on every column. Keep one.
--   2. Rows identical on every column except event_time, whose
--      timestamps are at most one second apart. The server sometimes
--      repeats the same instruction one second later. Keep one.
--
-- Rows that differ on any other column are NOT duplicates, even with
-- the same timestamp, so the grouping below covers every column apart
-- from event_time.
--
--   psql -U myousaf -d piscineds -h localhost -W -f ex02/remove_duplicates.sql

-- Sorting twenty million rows needs room.
SET work_mem = '512MB';

-- Pass 1: the exact duplicates. One sort, one delete.
DELETE FROM customers
WHERE ctid IN (
    SELECT ctid
    FROM (
        SELECT ctid,
               row_number() OVER (
                   PARTITION BY event_time, event_type, product_id,
                                price, user_id, user_session
                   ORDER BY ctid
               ) AS copy_number
        FROM customers
    ) numbered
    WHERE copy_number > 1
);

-- Pass 2: the one-second duplicates.
--
-- The rule has to be "drop a row when it lands within one second of
-- the last row that was KEPT", not "of the row before it". In a run of
-- 30, 31, 32 the row at 31 goes and the row at 32 stays, because 32 is
-- two seconds away from 30. That rule is sequential, so it takes
-- several passes.
--
-- Running those passes over the whole table would re-sort twenty
-- million rows every time. Only the rows that sit inside a one-second
-- run can ever move, and there are far fewer of them, so they are
-- lifted into a small working table first. Every later pass sorts only
-- that table. The rest of "customers" is never read again.

CREATE TEMP TABLE chain AS
WITH neighbours AS (
    SELECT ctid AS row_id,
           event_time, event_type, product_id, price,
           user_id, user_session,
           lag(event_time)  OVER same_group AS previous_time,
           lead(event_time) OVER same_group AS next_time
    FROM customers
    WINDOW same_group AS (
        PARTITION BY event_type, product_id, price, user_id, user_session
        ORDER BY event_time, ctid
    )
)
SELECT row_id, event_time, event_type, product_id, price,
       user_id, user_session
FROM neighbours
WHERE (previous_time IS NOT NULL
       AND event_time - previous_time <= interval '1 second')
   OR (next_time IS NOT NULL
       AND next_time - event_time <= interval '1 second');

CREATE TEMP TABLE doomed (row_id tid PRIMARY KEY);

DO $$
DECLARE
    removed bigint;
BEGIN
    LOOP
        WITH neighbours AS (
            SELECT row_id,
                   event_time,
                   lag(event_time, 1) OVER same_group AS previous_time,
                   lag(event_time, 2) OVER same_group AS time_before_that
            FROM chain
            WINDOW same_group AS (
                PARTITION BY event_type, product_id, price,
                             user_id, user_session
                ORDER BY event_time, row_id
            )
        ),
        flagged AS (
            SELECT row_id,
                   previous_time IS NOT NULL
                       AND event_time - previous_time
                           <= interval '1 second' AS is_duplicate,
                   time_before_that IS NOT NULL
                       AND previous_time - time_before_that
                           <= interval '1 second' AS previous_is_duplicate
            FROM neighbours
        ),
        gone AS (
            DELETE FROM chain
            USING flagged AS f
            WHERE chain.row_id = f.row_id
              AND f.is_duplicate
              AND NOT f.previous_is_duplicate
            RETURNING chain.row_id
        )
        INSERT INTO doomed (row_id) SELECT row_id FROM gone;

        GET DIAGNOSTICS removed = ROW_COUNT;
        RAISE NOTICE 'pass marked % rows', removed;
        EXIT WHEN removed = 0;
    END LOOP;
END $$;

-- The row identifiers above stay valid because nothing has touched
-- "customers" since they were read.
DELETE FROM customers AS c
USING doomed AS d
WHERE c.ctid = d.row_id;

DROP TABLE chain;
DROP TABLE doomed;

VACUUM (ANALYZE) customers;

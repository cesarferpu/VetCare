-- VetCare - Part G: local vs cloud comparison
-- Run the SAME script twice: once on the local PostgreSQL and once on the cloud database
-- (as the owner role). Record the numbers in README.md, section 6.

-- 1) Server-side time: the work done inside PostgreSQL (look at "Execution Time").
EXPLAIN (ANALYZE, BUFFERS)
SELECT o.full_name, count(DISTINCT an.animal_id) AS animals,
       count(ap.appointment_id) AS appointments
FROM vetcare.owner o
LEFT JOIN vetcare.animal an      ON an.owner_id = o.owner_id
LEFT JOIN vetcare.appointment ap ON ap.animal_id = an.animal_id
GROUP BY o.owner_id, o.full_name
ORDER BY appointments DESC;

-- 2) Client-side time: run this query alone with Ctrl+Enter and read the time shown by
--    DBeaver in the status bar under the results (for example "... 0.003s" locally).
--    That time also includes the network round-trip to the server.
SELECT count(*) AS owners FROM vetcare.owner;

-- 3) Configuration differences worth reporting.
SELECT name, setting, unit
FROM pg_settings
WHERE name IN ('server_version', 'max_connections', 'shared_buffers', 'work_mem',
               'ssl', 'TimeZone', 'default_transaction_isolation')
ORDER BY name;

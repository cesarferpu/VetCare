-- VetCare - Part F: baseline plans (BEFORE optimization)
-- Run after 01_prepare_benchmark_data.sql and before 03_create_indexes.sql.
-- EXPLAIN ANALYZE executes each SELECT and reports actual rows/time/buffers.

-- Query 1: list the animals belonging to one owner.
-- Expected baseline: a sequential scan of the large animal table is likely.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT a.animal_id, a.name, a.species
FROM vetcare.owner o
JOIN vetcare.animal a ON a.owner_id = o.owner_id
WHERE o.full_name = 'OPT_BENCH_OWNER_02500'
ORDER BY a.animal_id;

-- Query 2: find scheduled appointments in a narrow date/time range.
-- Expected baseline: a sequential scan is likely because the existing
-- unique indexes begin with veterinarian_id or animal_id, not scheduled_at.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT appointment_id, scheduled_at, animal_id, veterinarian_id, reason
FROM vetcare.appointment
WHERE status = 'SCHEDULED'
  AND scheduled_at >= TIMESTAMPTZ '2030-01-01 00:00:00+00'
  AND scheduled_at <  TIMESTAMPTZ '2030-01-03 00:00:00+00'
ORDER BY scheduled_at, appointment_id;

-- Query 3: calculate payments for one invoice.
-- The payment table has no index beginning with invoice_id in the baseline.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT invoice_id, SUM(amount) AS paid_total
FROM vetcare.payment
WHERE invoice_id = 1
GROUP BY invoice_id;

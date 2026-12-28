-- VetCare - Part F: plans AFTER optimization
-- Run after 03_create_indexes.sql. These are the same three queries
-- used in 02_explain_before_indexes.sql, so the comparison is fair.

-- Query 1: owner -> animals.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT a.animal_id, a.name, a.species
FROM vetcare.owner o
JOIN vetcare.animal a ON a.owner_id = o.owner_id
WHERE o.full_name = 'OPT_BENCH_OWNER_02500'
ORDER BY a.animal_id;

-- Query 2: scheduled appointments in a date/time range.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT appointment_id, scheduled_at, animal_id, veterinarian_id, reason
FROM vetcare.appointment
WHERE status = 'SCHEDULED'
  AND scheduled_at >= TIMESTAMPTZ '2030-01-01 00:00:00+00'
  AND scheduled_at <  TIMESTAMPTZ '2030-01-03 00:00:00+00'
ORDER BY scheduled_at, appointment_id;

-- Query 3: payments for one invoice.
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT invoice_id, SUM(amount) AS paid_total
FROM vetcare.payment
WHERE invoice_id = 1
GROUP BY invoice_id;

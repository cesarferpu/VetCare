-- VetCare - Part F: reproducible benchmark dataset
-- Run as the database owner (for example, postgres) after Parts B and C.
-- The script removes only previous rows tagged OPT_BENCH_* and creates
-- fictional benchmark rows. It does not delete the original VetCare seed data.

BEGIN;

-- Remove only the three indexes created by this optimization experiment,
-- so the BEFORE plans are measured without them on every fresh run.
DROP INDEX IF EXISTS vetcare.idx_animal_owner_animal;
DROP INDEX IF EXISTS vetcare.idx_appointment_scheduled_cover;
DROP INDEX IF EXISTS vetcare.idx_payment_invoice_cover;

-- Make the setup repeatable if a previous benchmark was not cleaned up.
DELETE FROM vetcare.payment p
USING vetcare.invoice i, vetcare.appointment ap
WHERE p.invoice_id = i.invoice_id
  AND i.appointment_id = ap.appointment_id
  AND ap.reason = 'OPT_BENCH_PAYMENT';

DELETE FROM vetcare.invoice_line il
USING vetcare.invoice i, vetcare.appointment ap
WHERE il.invoice_id = i.invoice_id
  AND i.appointment_id = ap.appointment_id
  AND ap.reason = 'OPT_BENCH_PAYMENT';

DELETE FROM vetcare.invoice i
USING vetcare.appointment ap
WHERE i.appointment_id = ap.appointment_id
  AND ap.reason = 'OPT_BENCH_PAYMENT';

DELETE FROM vetcare.appointment
WHERE reason IN ('OPT_BENCH_SCHEDULED', 'OPT_BENCH_PAYMENT');

DELETE FROM vetcare.animal
WHERE left(name, 17) = 'OPT_BENCH_ANIMAL_';

DELETE FROM vetcare.owner
WHERE left(full_name, 16) = 'OPT_BENCH_OWNER_';

-- 5,000 fictional owners.
INSERT INTO vetcare.owner (full_name, phone, email, address)
SELECT 'OPT_BENCH_OWNER_' || lpad(g::text, 5, '0'),
       'OPT' || lpad(g::text, 7, '0'),
       NULL,
       'Benchmark dataset'
FROM generate_series(1, 5000) AS g;

-- 20,000 fictional animals: four animals per benchmark owner.
INSERT INTO vetcare.animal (owner_id, name, species, breed, birth_date)
SELECT o.owner_id,
       'OPT_BENCH_ANIMAL_' || lpad(g::text, 5, '0'),
       'Dog',
       'Mixed',
       DATE '2020-01-01'
FROM generate_series(1, 20000) AS g
JOIN vetcare.owner o
  ON o.full_name = 'OPT_BENCH_OWNER_' || lpad((((g - 1) / 4) + 1)::text, 5, '0');

-- 20,000 scheduled appointments, each in a distinct 30-minute slot.
INSERT INTO vetcare.appointment
    (animal_id, veterinarian_id, scheduled_at, reason, status)
SELECT a.animal_id,
       1,
       TIMESTAMPTZ '2030-01-01 00:00:00+00' + (g - 1) * INTERVAL '30 minutes',
       'OPT_BENCH_SCHEDULED',
       'SCHEDULED'
FROM generate_series(1, 20000) AS g
JOIN vetcare.animal a
  ON a.name = 'OPT_BENCH_ANIMAL_' || lpad(g::text, 5, '0');

-- 5,000 completed appointments, with invoices, one line and one payment each.
-- These rows make the payment lookup large enough for a meaningful plan.
INSERT INTO vetcare.appointment
    (animal_id, veterinarian_id, scheduled_at, reason, status)
SELECT a.animal_id,
       1,
       TIMESTAMPTZ '2035-01-01 00:00:00+00' + (g - 1) * INTERVAL '30 minutes',
       'OPT_BENCH_PAYMENT',
       'COMPLETED'
FROM generate_series(1, 5000) AS g
JOIN vetcare.animal a
  ON a.name = 'OPT_BENCH_ANIMAL_' || lpad(g::text, 5, '0');

INSERT INTO vetcare.invoice (appointment_id)
SELECT ap.appointment_id
FROM vetcare.appointment ap
WHERE ap.reason = 'OPT_BENCH_PAYMENT';

INSERT INTO vetcare.invoice_line
    (invoice_id, line_no, description, quantity, unit_price)
SELECT i.invoice_id, 1, 'Optimization benchmark service', 1, 100.00
FROM vetcare.invoice i
JOIN vetcare.appointment ap ON ap.appointment_id = i.appointment_id
WHERE ap.reason = 'OPT_BENCH_PAYMENT';

INSERT INTO vetcare.payment (invoice_id, amount, method)
SELECT i.invoice_id, 25.00, 'CARD'
FROM vetcare.invoice i
JOIN vetcare.appointment ap ON ap.appointment_id = i.appointment_id
WHERE ap.reason = 'OPT_BENCH_PAYMENT';

COMMIT;

-- Refresh planner statistics before collecting the BEFORE plans.
ANALYZE vetcare.owner;
ANALYZE vetcare.animal;
ANALYZE vetcare.appointment;
ANALYZE vetcare.invoice;
ANALYZE vetcare.invoice_line;
ANALYZE vetcare.payment;

SELECT 'benchmark owners' AS dataset, COUNT(*) AS rows
FROM vetcare.owner WHERE left(full_name, 16) = 'OPT_BENCH_OWNER_'
UNION ALL
SELECT 'benchmark animals', COUNT(*)
FROM vetcare.animal WHERE left(name, 17) = 'OPT_BENCH_ANIMAL_'
UNION ALL
SELECT 'benchmark appointments', COUNT(*)
FROM vetcare.appointment WHERE reason IN ('OPT_BENCH_SCHEDULED', 'OPT_BENCH_PAYMENT')
UNION ALL
SELECT 'benchmark payments', COUNT(*)
FROM vetcare.payment p
JOIN vetcare.invoice i ON i.invoice_id = p.invoice_id
JOIN vetcare.appointment ap ON ap.appointment_id = i.appointment_id
WHERE ap.reason = 'OPT_BENCH_PAYMENT'
ORDER BY dataset;

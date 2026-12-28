-- VetCare - Part F: remove ONLY synthetic benchmark data after collecting evidence.
-- The three optimization indexes are intentionally kept in the database.

BEGIN;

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

COMMIT;

ANALYZE vetcare.owner;
ANALYZE vetcare.animal;
ANALYZE vetcare.appointment;
ANALYZE vetcare.invoice;
ANALYZE vetcare.invoice_line;
ANALYZE vetcare.payment;

SELECT 'remaining benchmark owners' AS check_name, COUNT(*) AS rows
FROM vetcare.owner WHERE left(full_name, 16) = 'OPT_BENCH_OWNER_'
UNION ALL
SELECT 'remaining benchmark animals', COUNT(*)
FROM vetcare.animal WHERE left(name, 17) = 'OPT_BENCH_ANIMAL_'
UNION ALL
SELECT 'remaining benchmark appointments', COUNT(*)
FROM vetcare.appointment WHERE reason IN ('OPT_BENCH_SCHEDULED', 'OPT_BENCH_PAYMENT')
ORDER BY check_name;

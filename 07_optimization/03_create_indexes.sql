-- VetCare - Part F: justified indexes
-- Run after saving the BEFORE plans.

-- Supports owner -> animals lookups and keeps the requested order.
-- INCLUDE makes the index cover the displayed animal attributes.
CREATE INDEX IF NOT EXISTS idx_animal_owner_animal
ON vetcare.animal (owner_id, animal_id)
INCLUDE (name, species);

-- Supports the common receptionist query for scheduled appointments
-- in a date/time range. The partial predicate excludes cancelled/completed rows.
CREATE INDEX IF NOT EXISTS idx_appointment_scheduled_cover
ON vetcare.appointment (scheduled_at, appointment_id)
INCLUDE (animal_id, veterinarian_id, reason)
WHERE status = 'SCHEDULED';

-- Supports invoice payment aggregation and can cover the amount column.
CREATE INDEX IF NOT EXISTS idx_payment_invoice_cover
ON vetcare.payment (invoice_id)
INCLUDE (amount);

ANALYZE vetcare.animal;
ANALYZE vetcare.appointment;
ANALYZE vetcare.payment;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'vetcare'
  AND indexname IN (
      'idx_animal_owner_animal',
      'idx_appointment_scheduled_cover',
      'idx_payment_invoice_cover'
  )
ORDER BY indexname;

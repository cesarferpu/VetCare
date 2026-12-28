-- VetCare - Part C: basic INSERT, UPDATE and DELETE examples.
-- These operations are rolled back to keep the original seed data unchanged.
BEGIN;

-- Register a temporary owner and display the generated identifier.
-- The returned identifier is also used to update and delete the same row.
DO $$
DECLARE
    new_owner_id INTEGER;
BEGIN
    INSERT INTO vetcare.owner (full_name, phone, email)
    VALUES ('Temporary Demo Owner', '900009999', 'temporary@example.com')
    RETURNING owner_id INTO new_owner_id;
    RAISE NOTICE 'New owner ID: %', new_owner_id;

    UPDATE vetcare.owner SET phone = '900009998'
    WHERE owner_id = new_owner_id;
    RAISE NOTICE 'Owner contact updated';

    DELETE FROM vetcare.owner WHERE owner_id = new_owner_id;
    RAISE NOTICE 'Temporary owner deleted';
END;
$$;

-- Update the reason of a scheduled appointment and display the result.
UPDATE vetcare.appointment
SET reason = 'Updated follow-up reason'
WHERE appointment_id = 6 AND status = 'SCHEDULED'
RETURNING appointment_id, reason, status;

ROLLBACK;

-- Verify that the original appointment reason was restored.
SELECT appointment_id, reason, status
FROM vetcare.appointment
WHERE appointment_id = 6;

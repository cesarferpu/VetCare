-- VetCare - Part B: basic integrity tests
-- Run after the creation and seed scripts. No test data is committed.
BEGIN;

-- Expected table counts: 6, 7, 3, 10, 5, 6, 5, 5, 4, 4, 7, 4.
SELECT 'owner' AS table_name, COUNT(*) AS row_count FROM vetcare.owner
UNION ALL SELECT 'animal', COUNT(*) FROM vetcare.animal
UNION ALL SELECT 'veterinarian', COUNT(*) FROM vetcare.veterinarian
UNION ALL SELECT 'appointment', COUNT(*) FROM vetcare.appointment
UNION ALL SELECT 'medical_record', COUNT(*) FROM vetcare.medical_record
UNION ALL SELECT 'diagnosis', COUNT(*) FROM vetcare.diagnosis
UNION ALL SELECT 'treatment', COUNT(*) FROM vetcare.treatment
UNION ALL SELECT 'medication', COUNT(*) FROM vetcare.medication
UNION ALL SELECT 'treatment_medication', COUNT(*) FROM vetcare.treatment_medication
UNION ALL SELECT 'invoice', COUNT(*) FROM vetcare.invoice
UNION ALL SELECT 'invoice_line', COUNT(*) FROM vetcare.invoice_line
UNION ALL SELECT 'payment', COUNT(*) FROM vetcare.payment;

-- Invalid operations are isolated so the script can continue.
DO $$
BEGIN
    BEGIN
        INSERT INTO vetcare.animal (owner_id, name, species) VALUES (-1, 'Test', 'Dog');
        RAISE EXCEPTION 'FAIL: nonexistent owner accepted';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS: nonexistent owner rejected';
    END;

    BEGIN
        INSERT INTO vetcare.owner (full_name, phone) VALUES ('Test', NULL);
        RAISE EXCEPTION 'FAIL: missing phone accepted';
    EXCEPTION WHEN not_null_violation THEN
        RAISE NOTICE 'PASS: missing phone rejected';
    END;

    BEGIN
        INSERT INTO vetcare.veterinarian (full_name, license_number) VALUES ('Test', 'VET001');
        RAISE EXCEPTION 'FAIL: duplicate license accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: duplicate license rejected';
    END;

    BEGIN
        INSERT INTO vetcare.medication (name, form, strength) VALUES ('Demo Medicine A', 'Tablet', 'Low');
        RAISE EXCEPTION 'FAIL: duplicate medication accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: duplicate medication rejected';
    END;

    BEGIN
        INSERT INTO vetcare.animal (owner_id, name, species, birth_date)
        VALUES (1, 'Test', 'Dog', CURRENT_DATE + 1);
        RAISE EXCEPTION 'FAIL: future birth date accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: future birth date rejected';
    END;

    BEGIN
        INSERT INTO vetcare.appointment (animal_id, veterinarian_id, scheduled_at, reason, status)
        VALUES (7, 1, '2027-01-05 09:00+00', 'Test', 'SCHEDULED');
        RAISE EXCEPTION 'FAIL: double booking accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: double booking rejected';
    END;

    BEGIN
        INSERT INTO vetcare.appointment (animal_id, veterinarian_id, scheduled_at, reason)
        VALUES (7, 2, '2027-01-05 09:15+00', 'Test');
        RAISE EXCEPTION 'FAIL: invalid slot accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: invalid slot rejected';
    END;

    BEGIN
        UPDATE vetcare.appointment SET status = 'INVALID' WHERE appointment_id = 6;
        RAISE EXCEPTION 'FAIL: invalid status accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: invalid status rejected';
    END;

    BEGIN
        INSERT INTO vetcare.medical_record (appointment_id, clinical_notes) VALUES (6, 'Test');
        RAISE EXCEPTION 'FAIL: record for scheduled appointment accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: record for scheduled appointment rejected';
    END;

    BEGIN
        INSERT INTO vetcare.medical_record (appointment_id, clinical_notes) VALUES (1, 'Test');
        RAISE EXCEPTION 'FAIL: second medical record accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: second medical record rejected';
    END;

    BEGIN
        UPDATE vetcare.appointment SET status = 'CANCELLED' WHERE appointment_id = 1;
        RAISE EXCEPTION 'FAIL: completed appointment cancelled';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: completed appointment protected';
    END;

    BEGIN
        INSERT INTO vetcare.treatment_medication (treatment_id, medication_id, dose, frequency, duration_days)
        VALUES (2, 1, 'Test', 'Test', 1);
        RAISE EXCEPTION 'FAIL: duplicate treatment medication accepted';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'PASS: composite primary key enforced';
    END;

    BEGIN
        INSERT INTO vetcare.payment (invoice_id, amount, method) VALUES (3, -5, 'CARD');
        RAISE EXCEPTION 'FAIL: negative payment accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: negative payment rejected';
    END;

    BEGIN
        INSERT INTO vetcare.payment (invoice_id, amount, method) VALUES (1, 1, 'CARD');
        RAISE EXCEPTION 'FAIL: overpayment accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: overpayment rejected';
    END;

    BEGIN
        UPDATE vetcare.invoice_line SET unit_price = 1 WHERE invoice_id = 1 AND line_no = 1;
        RAISE EXCEPTION 'FAIL: invoice reduced below paid amount';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: invoice total protected';
    END;

    BEGIN
        INSERT INTO vetcare.invoice (appointment_id) VALUES (5);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'FAIL: empty invoice accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: invoice without lines rejected';
    END;

    BEGIN
        DELETE FROM vetcare.owner WHERE owner_id = 1;
        RAISE EXCEPTION 'FAIL: owner with animals deleted';
    EXCEPTION WHEN foreign_key_violation OR SQLSTATE '23001' THEN
        RAISE NOTICE 'PASS: referenced owner protected';
    END;
END;
$$;

-- Valid operation: a partial payment on invoice 3.
INSERT INTO vetcare.payment (invoice_id, amount, method)
VALUES (3, 10.00, 'CARD') RETURNING payment_id, invoice_id, amount;

-- Expected paid amount inside the test transaction: 10.00.
SELECT SUM(amount) AS paid_inside_test
FROM vetcare.payment WHERE invoice_id = 3;

ROLLBACK;

-- Expected paid amount after rollback: 0.00.
SELECT COALESCE(SUM(amount), 0.00) AS paid_after_rollback
FROM vetcare.payment WHERE invoice_id = 3;

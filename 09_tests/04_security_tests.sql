-- VetCare - Part E: permission tests
-- Run as the database administrator after 06_security/01_create_roles_and_grants.sql.
-- Each transaction is rolled back, so the test rows are not kept.

-- 1) Receptionist: permitted owner registration; payment access is denied.
BEGIN;
SET LOCAL ROLE vetcare_receptionist;
DO $$
DECLARE
    v_owner_id INTEGER;
BEGIN
    INSERT INTO vetcare.owner (full_name, phone, email, address)
    VALUES ('Security Test Owner', '900009901', NULL, 'Test')
    RETURNING owner_id INTO v_owner_id;
    RAISE NOTICE 'PASS: receptionist can register an owner (temporary id=%)', v_owner_id;

    BEGIN
        PERFORM 1 FROM vetcare.payment LIMIT 1;
        RAISE EXCEPTION 'FAIL: receptionist can read payments';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: receptionist cannot read payments';
    END;

    BEGIN
        INSERT INTO vetcare.payment (invoice_id, amount, method)
        VALUES (3, 1.00, 'CASH');
        RAISE EXCEPTION 'FAIL: receptionist can register payments';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: receptionist cannot register payments';
    END;
END;
$$;
ROLLBACK;

-- 2) Veterinarian: permitted clinical update; invoice access is denied.
BEGIN;
SET LOCAL ROLE vetcare_veterinarian;
DO $$
DECLARE
    v_diagnosis_id INTEGER;
BEGIN
    PERFORM 1 FROM vetcare.medical_record LIMIT 1;
    INSERT INTO vetcare.diagnosis (record_id, description)
    VALUES (1, 'Temporary security permission test')
    RETURNING diagnosis_id INTO v_diagnosis_id;
    RAISE NOTICE 'PASS: veterinarian can add a diagnosis (temporary id=%)', v_diagnosis_id;

    BEGIN
        PERFORM 1 FROM vetcare.invoice LIMIT 1;
        RAISE EXCEPTION 'FAIL: veterinarian can read invoices';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: veterinarian cannot read invoices';
    END;
END;
$$;
ROLLBACK;

-- 3) Accountant: permitted payment registration; clinical-record access is denied.
-- Invoice 3 exists in the Part B seed data and has an outstanding balance.
BEGIN;
SET LOCAL ROLE vetcare_accountant;
DO $$
DECLARE
    v_payment_id INTEGER;
BEGIN
    PERFORM 1 FROM vetcare.vw_invoice_balance LIMIT 1;
    INSERT INTO vetcare.payment (invoice_id, amount, method)
    VALUES (3, 1.00, 'CASH')
    RETURNING payment_id INTO v_payment_id;
    RAISE NOTICE 'PASS: accountant can register a payment (temporary id=%)', v_payment_id;

    BEGIN
        PERFORM 1 FROM vetcare.medical_record LIMIT 1;
        RAISE EXCEPTION 'FAIL: accountant can read medical records';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: accountant cannot read medical records';
    END;
END;
$$;
ROLLBACK;

-- Expected: seven PASS notices. All temporary inserts have been rolled back.

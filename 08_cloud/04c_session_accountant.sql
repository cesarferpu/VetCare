-- VetCare - Part G: remote session test, ACCOUNTANT profile
-- Run in a DBeaver connection that logs in as vetcare_accounting_login (NOT the owner).
-- All test changes are rolled back.

-- 1) Who and where.
SELECT current_user, session_user, current_database(), inet_server_addr() AS server_address;

-- 2) Permitted read: invoice balances.
SELECT invoice_id, invoice_total, paid_total, balance
FROM vetcare.vw_invoice_balance
ORDER BY invoice_id;

-- 3) Permitted and denied operations (expected: four PASS notices).
-- Invoice 3 has an outstanding balance in the seed data.
BEGIN;
DO $$
DECLARE
    v_payment_id INTEGER;
BEGIN
    INSERT INTO vetcare.payment (invoice_id, amount, method)
    VALUES (3, 1.00, 'CASH')
    RETURNING payment_id INTO v_payment_id;
    RAISE NOTICE 'PASS: accountant can register a payment remotely (temporary id=%)', v_payment_id;

    BEGIN
        PERFORM 1 FROM vetcare.medical_record LIMIT 1;
        RAISE EXCEPTION 'FAIL: accountant can read medical records';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: accountant cannot read medical records';
    END;

    BEGIN
        UPDATE vetcare.payment SET amount = 999 WHERE payment_id = v_payment_id;
        RAISE EXCEPTION 'FAIL: accountant can change registered payments';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: accountant cannot change registered payments';
    END;

    BEGIN
        DELETE FROM vetcare.payment WHERE payment_id = v_payment_id;
        RAISE EXCEPTION 'FAIL: accountant can delete payments';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: accountant cannot delete payments';
    END;
END;
$$;
ROLLBACK;

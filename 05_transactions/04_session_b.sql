-- Part D: concurrency, session B.
-- Run on a DIFFERENT connection while session A is still open.
BEGIN ISOLATION LEVEL READ COMMITTED;

-- This SELECT does not lock the invoice. Expected balance: 35.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

-- This statement waits for session A to release its invoice lock.
SELECT invoice_id, appointment_id
FROM vetcare.invoice
WHERE appointment_id = 5
FOR UPDATE;

-- Once session A commits, a new statement sees the remaining balance of 10.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

-- Try another payment of 25. The Part B trigger must reject it.
-- Catch the expected error so that the script can continue.
DO $$
BEGIN
    INSERT INTO vetcare.payment (invoice_id, amount, method)
    SELECT invoice_id, 25.00, 'CASH'
    FROM vetcare.invoice WHERE appointment_id = 5;

    RAISE EXCEPTION 'FAIL: concurrent overpayment was accepted';
EXCEPTION WHEN check_violation THEN
    IF SQLERRM <> 'Payments exceed the invoice total' THEN
        RAISE;
    END IF;
    RAISE NOTICE 'PASS: second payment rejected: %', SQLERRM;
END;
$$;

ROLLBACK;

-- Expected final paid_total = 40.00, balance = 10.00.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

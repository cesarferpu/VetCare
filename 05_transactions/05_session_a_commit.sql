-- Part D: concurrency, session A, step 2.
-- Run ONLY on the same connection that ran 03_session_a_start.sql.
-- Wait until session B is blocked before executing this file.
COMMIT;

-- The lock is released and session B can continue.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

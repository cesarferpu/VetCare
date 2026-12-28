-- Part D: demonstrate rollback of an additional payment.
-- Run after 01_commit_workflow.sql, before the concurrency demo.
BEGIN;

-- Expected balance before the new payment: 35.00.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

INSERT INTO vetcare.payment (invoice_id, amount, method)
SELECT invoice_id, 10.00, 'CASH'
FROM vetcare.invoice WHERE appointment_id = 5
RETURNING payment_id, invoice_id, amount;

-- Expected paid_total = 25.00, balance = 25.00.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

ROLLBACK;

-- Expected paid_total = 15.00, balance = 35.00 again.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

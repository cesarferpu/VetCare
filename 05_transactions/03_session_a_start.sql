-- Part D: concurrency, session A, step 1.
-- Run in connection A, leaving this transaction OPEN.
BEGIN ISOLATION LEVEL READ COMMITTED;

-- Lock the invoice before registering a payment.
SELECT invoice_id, appointment_id
FROM vetcare.invoice
WHERE appointment_id = 5
FOR UPDATE;

SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

INSERT INTO vetcare.payment (invoice_id, amount, method)
SELECT invoice_id, 25.00, 'CARD'
FROM vetcare.invoice WHERE appointment_id = 5;

-- In session A only: paid_total = 40, balance = 10.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

-- Do not commit yet. Start 04_session_b.sql on another connection.

-- Part D: create an invoice, its lines and its first payment in one transaction.
-- Run on the original seed data, after Parts B and C.
BEGIN;

-- Appointment 5 is completed and has no invoice in the seed data.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM vetcare.appointment
        WHERE appointment_id = 5 AND status = 'COMPLETED'
    ) OR EXISTS (
        SELECT 1 FROM vetcare.invoice WHERE appointment_id = 5
    ) THEN
        RAISE EXCEPTION 'Use the original seed data or clean up the previous demo first';
    END IF;
END;
$$;

INSERT INTO vetcare.invoice (appointment_id)
VALUES (5)
RETURNING invoice_id, appointment_id;

INSERT INTO vetcare.invoice_line (invoice_id, line_no, description, quantity, unit_price)
SELECT invoice_id, 1, 'D demo consultation', 1, 30.00
FROM vetcare.invoice WHERE appointment_id = 5;

INSERT INTO vetcare.invoice_line (invoice_id, line_no, description, quantity, unit_price)
SELECT invoice_id, 2, 'D demo service', 1, 20.00
FROM vetcare.invoice WHERE appointment_id = 5;

INSERT INTO vetcare.payment (invoice_id, amount, method)
SELECT invoice_id, 15.00, 'CARD'
FROM vetcare.invoice WHERE appointment_id = 5;

-- Expected: invoice_total = 50, paid_total = 15, balance = 35.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

COMMIT;

-- The invoice and its payment still exist after COMMIT.
SELECT * FROM vetcare.vw_invoice_balance WHERE appointment_id = 5;

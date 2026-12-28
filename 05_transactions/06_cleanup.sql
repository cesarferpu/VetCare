-- Part D: remove only the demonstration invoice and its dependent rows.
-- Use a dedicated test database, after both sessions have ended.
-- The guard prevents deleting an unrelated invoice for appointment 5.
BEGIN;

SELECT invoice_id FROM vetcare.invoice WHERE appointment_id = 5 FOR UPDATE;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM vetcare.invoice WHERE appointment_id = 5)
       AND NOT EXISTS (
        SELECT 1 FROM vetcare.invoice i
        JOIN vetcare.invoice_line l1 ON l1.invoice_id = i.invoice_id
        JOIN vetcare.invoice_line l2 ON l2.invoice_id = i.invoice_id
        WHERE i.appointment_id = 5
          AND l1.line_no = 1 AND l1.description = 'D demo consultation'
          AND l1.quantity = 1 AND l1.unit_price = 30.00
          AND l2.line_no = 2 AND l2.description = 'D demo service'
          AND l2.quantity = 1 AND l2.unit_price = 20.00
          AND (SELECT COUNT(*) FROM vetcare.invoice_line l
               WHERE l.invoice_id = i.invoice_id) = 2
    ) THEN
        RAISE EXCEPTION 'Not a Part D demonstration invoice; cleanup cancelled';
    END IF;
END;
$$;

-- Delete dependent rows first to respect the foreign keys and balance check.
DELETE FROM vetcare.payment
WHERE invoice_id IN (SELECT invoice_id FROM vetcare.invoice WHERE appointment_id = 5);

DELETE FROM vetcare.invoice_line
WHERE invoice_id IN (SELECT invoice_id FROM vetcare.invoice WHERE appointment_id = 5);

DELETE FROM vetcare.invoice WHERE appointment_id = 5;

COMMIT;

-- Expected: 4 invoices, 4 payments and total outstanding amount = 95.00.
SELECT COUNT(*) AS invoices, SUM(balance) AS total_outstanding
FROM vetcare.vw_invoice_balance;
SELECT COUNT(*) AS payments FROM vetcare.payment;

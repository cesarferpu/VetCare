-- VetCare - Part C: database objects
-- Run after the Part B creation and seed scripts.
BEGIN;

-- Invoice totals and payments are calculated separately to avoid counting
-- the same invoice line or payment more than once when joining tables.
CREATE OR REPLACE VIEW vetcare.vw_invoice_balance AS
SELECT i.invoice_id, i.appointment_id, a.owner_id,
       COALESCE(l.invoice_total, 0)::NUMERIC(12,2) AS invoice_total,
       COALESCE(p.paid_total, 0)::NUMERIC(12,2) AS paid_total,
       (COALESCE(l.invoice_total, 0) - COALESCE(p.paid_total, 0))::NUMERIC(12,2) AS balance
FROM vetcare.invoice i
JOIN vetcare.appointment ap ON ap.appointment_id = i.appointment_id
JOIN vetcare.animal a ON a.animal_id = ap.animal_id
LEFT JOIN (
    SELECT invoice_id, SUM(quantity * unit_price) AS invoice_total
    FROM vetcare.invoice_line
    GROUP BY invoice_id
) l ON l.invoice_id = i.invoice_id
LEFT JOIN (
    SELECT invoice_id, SUM(amount) AS paid_total
    FROM vetcare.payment
    GROUP BY invoice_id
) p ON p.invoice_id = i.invoice_id;

-- Return the unpaid balance of one invoice, or NULL if it does not exist.
CREATE OR REPLACE FUNCTION vetcare.fn_invoice_balance(p_invoice_id INTEGER)
RETURNS NUMERIC(12,2)
LANGUAGE sql STABLE
AS $$
    SELECT balance
    FROM vetcare.vw_invoice_balance
    WHERE invoice_id = p_invoice_id;
$$;

COMMIT;

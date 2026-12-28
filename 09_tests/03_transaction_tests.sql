-- Part D: verify the final result after the concurrency demo.
-- Run after A commits and B rolls back, before cleanup.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM vetcare.vw_invoice_balance
        WHERE appointment_id = 5 AND invoice_total = 50.00
          AND paid_total = 40.00 AND balance = 10.00
    ) THEN
        RAISE EXCEPTION 'FAIL: unexpected final invoice balance';
    END IF;
    RAISE NOTICE 'PASS: invoice total = 50, paid = 40, balance = 10';

    IF (SELECT COUNT(*) FROM vetcare.invoice_line l
        JOIN vetcare.invoice i ON i.invoice_id = l.invoice_id
        WHERE i.appointment_id = 5) <> 2 THEN
        RAISE EXCEPTION 'FAIL: expected two invoice lines';
    END IF;
    RAISE NOTICE 'PASS: both committed invoice lines remain';

    IF (SELECT COUNT(*) FROM vetcare.payment p
        JOIN vetcare.invoice i ON i.invoice_id = p.invoice_id
        WHERE i.appointment_id = 5) <> 2 OR NOT EXISTS (
        SELECT 1 FROM vetcare.payment p
        JOIN vetcare.invoice i ON i.invoice_id = p.invoice_id
        WHERE i.appointment_id = 5 AND p.amount = 15.00 AND p.method = 'CARD'
    ) OR NOT EXISTS (
        SELECT 1 FROM vetcare.payment p
        JOIN vetcare.invoice i ON i.invoice_id = p.invoice_id
        WHERE i.appointment_id = 5 AND p.amount = 25.00 AND p.method = 'CARD'
    ) THEN
        RAISE EXCEPTION 'FAIL: expected only the original payment and session A payment';
    END IF;
    RAISE NOTICE 'PASS: rolled-back and rejected payments were not stored';
END;
$$;

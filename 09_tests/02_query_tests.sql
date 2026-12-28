-- VetCare - Part C: checks against the original Part B seed data.
-- Run after 01_database_objects.sql. These checks do not modify any rows.
-- A failed check raises an error. A successful check prints a PASS notice.
DO $$
BEGIN
    -- One row per invoice, including invoices without payments.
    IF (SELECT COUNT(*) FROM vetcare.vw_invoice_balance) <> 4 THEN
        RAISE EXCEPTION 'FAIL: expected four invoice balances';
    END IF;
    RAISE NOTICE 'PASS: four invoice balances';

    -- Compare every invoice, including the invoice with two lines and payments.
    IF EXISTS (
        SELECT invoice_id, owner_id, invoice_total, paid_total, balance
        FROM vetcare.vw_invoice_balance
        EXCEPT
        SELECT * FROM (VALUES
            (1, 1, 50.00, 50.00, 0.00),
            (2, 1, 50.00, 15.00, 35.00),
            (3, 2, 60.00, 0.00, 60.00),
            (4, 3, 25.00, 25.00, 0.00)
        ) AS expected(invoice_id, owner_id, invoice_total, paid_total, balance)
    ) THEN
        RAISE EXCEPTION 'FAIL: invoice totals differ from expected values';
    END IF;
    RAISE NOTICE 'PASS: all invoice totals are correct';

    IF vetcare.fn_invoice_balance(1) IS DISTINCT FROM 0.00 THEN
        RAISE EXCEPTION 'FAIL: fully paid invoice';
    END IF;
    RAISE NOTICE 'PASS: fully paid invoice';

    IF vetcare.fn_invoice_balance(2) IS DISTINCT FROM 35.00 THEN
        RAISE EXCEPTION 'FAIL: partially paid invoice';
    END IF;
    RAISE NOTICE 'PASS: partially paid invoice';

    IF vetcare.fn_invoice_balance(3) IS DISTINCT FROM 60.00 THEN
        RAISE EXCEPTION 'FAIL: unpaid invoice';
    END IF;
    RAISE NOTICE 'PASS: unpaid invoice';

    IF vetcare.fn_invoice_balance(-1) IS NOT NULL THEN
        RAISE EXCEPTION 'FAIL: nonexistent invoice';
    END IF;
    RAISE NOTICE 'PASS: nonexistent invoice returns NULL';

    IF (SELECT SUM(balance) FROM vetcare.vw_invoice_balance) IS DISTINCT FROM 95.00 THEN
        RAISE EXCEPTION 'FAIL: total outstanding amount';
    END IF;
    RAISE NOTICE 'PASS: total outstanding amount is 95.00';
END;
$$;

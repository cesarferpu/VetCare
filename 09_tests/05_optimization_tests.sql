-- VetCare - Part F: checks for the optimization experiment.
-- Run after 01_prepare_benchmark_data.sql and 03_create_indexes.sql,
-- but BEFORE 05_cleanup_benchmark_data.sql.

DO $$
DECLARE
    v_count BIGINT;
    v_total NUMERIC(12,2);
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM vetcare.owner
    WHERE left(full_name, 16) = 'OPT_BENCH_OWNER_';
    IF v_count <> 5000 THEN
        RAISE EXCEPTION 'FAIL: expected 5000 benchmark owners, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: 5000 benchmark owners created';

    SELECT COUNT(*) INTO v_count
    FROM vetcare.animal
    WHERE left(name, 17) = 'OPT_BENCH_ANIMAL_';
    IF v_count <> 20000 THEN
        RAISE EXCEPTION 'FAIL: expected 20000 benchmark animals, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: 20000 benchmark animals created';

    SELECT COUNT(*) INTO v_count
    FROM vetcare.appointment
    WHERE reason = 'OPT_BENCH_SCHEDULED';
    IF v_count <> 20000 THEN
        RAISE EXCEPTION 'FAIL: expected 20000 benchmark scheduled appointments, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: 20000 benchmark scheduled appointments created';

    SELECT COUNT(*) INTO v_count
    FROM vetcare.payment p
    JOIN vetcare.invoice i ON i.invoice_id = p.invoice_id
    JOIN vetcare.appointment ap ON ap.appointment_id = i.appointment_id
    WHERE ap.reason = 'OPT_BENCH_PAYMENT';
    IF v_count <> 5000 THEN
        RAISE EXCEPTION 'FAIL: expected 5000 benchmark payments, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: 5000 benchmark invoice payments created';

    SELECT COUNT(*) INTO v_count
    FROM vetcare.owner o
    JOIN vetcare.animal a ON a.owner_id = o.owner_id
    WHERE o.full_name = 'OPT_BENCH_OWNER_02500';
    IF v_count <> 4 THEN
        RAISE EXCEPTION 'FAIL: expected 4 animals for benchmark owner, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: owner lookup returns four animals';

    SELECT COUNT(*) INTO v_count
    FROM vetcare.appointment
    WHERE status = 'SCHEDULED'
      AND scheduled_at >= TIMESTAMPTZ '2030-01-01 00:00:00+00'
      AND scheduled_at <  TIMESTAMPTZ '2030-01-03 00:00:00+00';
    IF v_count <> 96 THEN
        RAISE EXCEPTION 'FAIL: expected 96 scheduled appointments in the test window, got %', v_count;
    END IF;
    RAISE NOTICE 'PASS: scheduled appointment range returns 96 rows';

    SELECT COALESCE(SUM(amount), 0)::NUMERIC(12,2) INTO v_total
    FROM vetcare.payment
    WHERE invoice_id = 1;
    IF v_total <> 50.00 THEN
        RAISE EXCEPTION 'FAIL: expected 50.00 paid for invoice 1, got %', v_total;
    END IF;
    RAISE NOTICE 'PASS: payment aggregation for invoice 1 is correct';

    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'vetcare' AND indexname = 'idx_animal_owner_animal')
       OR NOT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'vetcare' AND indexname = 'idx_appointment_scheduled_cover')
       OR NOT EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'vetcare' AND indexname = 'idx_payment_invoice_cover') THEN
        RAISE EXCEPTION 'FAIL: one or more optimization indexes are missing';
    END IF;
    RAISE NOTICE 'PASS: all three optimization indexes exist';
END;
$$;

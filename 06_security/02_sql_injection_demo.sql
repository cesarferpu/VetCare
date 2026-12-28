-- VetCare - Part E: controlled SQL injection example and parameterized prevention
-- Run after Part B seed data and 06_security/01_create_roles_and_grants.sql.
-- This demonstration only counts rows; it does not expose or modify owner data.

BEGIN;
SET LOCAL ROLE vetcare_receptionist;

DO $$
DECLARE
    v_input TEXT := 'x'' OR ''1''=''1'' --';
    v_vulnerable_sql TEXT;
    v_vulnerable_count BIGINT;
    v_safe_count BIGINT;
    v_total_count BIGINT;
BEGIN
    SELECT COUNT(*) INTO v_total_count
    FROM vetcare.owner;

    IF v_total_count = 0 THEN
        RAISE EXCEPTION 'Run this demonstration after loading the Part B seed data';
    END IF;

    -- VULNERABLE: concatenating user input changes the WHERE condition.
    v_vulnerable_sql :=
        'SELECT COUNT(*) FROM vetcare.owner WHERE full_name = ''' || v_input || '''';
    EXECUTE v_vulnerable_sql INTO v_vulnerable_count;

    -- SAFE: $1 is a value, not SQL syntax. USING binds the supplied text separately.
    EXECUTE
        'SELECT COUNT(*) FROM vetcare.owner WHERE full_name = $1'
        INTO v_safe_count
        USING v_input;

    RAISE NOTICE 'Controlled input: %', v_input;
    RAISE NOTICE 'Vulnerable concatenated query returned % rows (all % owners)',
        v_vulnerable_count, v_total_count;
    RAISE NOTICE 'Parameterized query returned % rows', v_safe_count;

    IF v_vulnerable_count <> v_total_count OR v_safe_count <> 0 THEN
        RAISE EXCEPTION 'FAIL: SQL injection demonstration did not produce the expected result';
    END IF;

    RAISE NOTICE 'PASS: parameterized query treats the input as data, not SQL code';
END;
$$;

ROLLBACK;

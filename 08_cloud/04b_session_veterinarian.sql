-- VetCare - Part G: remote session test, VETERINARIAN profile
-- Run in a DBeaver connection that logs in as vetcare_vet_login (NOT the owner).
-- All test changes are rolled back.

-- 1) Who and where.
SELECT current_user, session_user, current_database(), inet_server_addr() AS server_address;

-- 2) Permitted read: completed appointments with their clinical notes.
SELECT ap.appointment_id, ap.scheduled_at, an.name AS animal, mr.clinical_notes
FROM vetcare.appointment ap
JOIN vetcare.animal an        ON an.animal_id = ap.animal_id
JOIN vetcare.medical_record mr ON mr.appointment_id = ap.appointment_id
ORDER BY ap.scheduled_at;

-- 3) Permitted and denied operations (expected: four PASS notices).
BEGIN;
DO $$
DECLARE
    v_diagnosis_id INTEGER;
BEGIN
    INSERT INTO vetcare.diagnosis (record_id, description)
    VALUES (1, 'Temporary cloud permission test')
    RETURNING diagnosis_id INTO v_diagnosis_id;
    RAISE NOTICE 'PASS: veterinarian can add a diagnosis remotely (temporary id=%)', v_diagnosis_id;

    BEGIN
        PERFORM 1 FROM vetcare.invoice LIMIT 1;
        RAISE EXCEPTION 'FAIL: veterinarian can read invoices';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: veterinarian cannot read invoices';
    END;

    BEGIN
        INSERT INTO vetcare.owner (full_name, phone) VALUES ('Not allowed', '900009912');
        RAISE EXCEPTION 'FAIL: veterinarian can register owners';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: veterinarian cannot register owners';
    END;

    BEGIN
        DELETE FROM vetcare.diagnosis WHERE diagnosis_id = v_diagnosis_id;
        RAISE EXCEPTION 'FAIL: veterinarian can delete diagnoses';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: veterinarian cannot delete diagnoses';
    END;
END;
$$;
ROLLBACK;

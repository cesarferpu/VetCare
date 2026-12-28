-- VetCare - Part G: remote session test, RECEPTIONIST profile
-- Run in a DBeaver connection that logs in as vetcare_reception_login (NOT the owner).
-- No SET ROLE is used: the privileges come from the real login account.
-- All test changes are rolled back.

-- 1) Who and where: a real remote login, not the administrator.
SELECT current_user, session_user, current_database(), inet_server_addr() AS server_address;

-- 2) Permitted read: owners and their animals.
SELECT o.owner_id, o.full_name, a.name AS animal, a.species
FROM vetcare.owner o
LEFT JOIN vetcare.animal a ON a.owner_id = o.owner_id
ORDER BY o.owner_id, a.name;

-- 3) Permitted and denied operations (expected: four PASS notices in the Output tab).
BEGIN;
DO $$
DECLARE
    v_owner_id INTEGER;
BEGIN
    INSERT INTO vetcare.owner (full_name, phone, email, address)
    VALUES ('Cloud Test Owner', '900009911', NULL, 'Test')
    RETURNING owner_id INTO v_owner_id;
    RAISE NOTICE 'PASS: receptionist can register an owner remotely (temporary id=%)', v_owner_id;

    BEGIN
        PERFORM 1 FROM vetcare.payment LIMIT 1;
        RAISE EXCEPTION 'FAIL: receptionist can read payments';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: receptionist cannot read payments';
    END;

    BEGIN
        PERFORM 1 FROM vetcare.medical_record LIMIT 1;
        RAISE EXCEPTION 'FAIL: receptionist can read medical records';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: receptionist cannot read medical records';
    END;

    BEGIN
        DELETE FROM vetcare.owner WHERE owner_id = v_owner_id;
        RAISE EXCEPTION 'FAIL: receptionist can delete owners';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS: receptionist cannot delete owners';
    END;
END;
$$;
ROLLBACK;

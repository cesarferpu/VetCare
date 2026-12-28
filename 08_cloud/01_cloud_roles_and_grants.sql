-- VetCare - Part G: cloud version of the Part E roles and grants
-- Same privileges as 06_security/01_create_roles_and_grants.sql, adapted for a managed
-- PostgreSQL service. Run in the cloud database as the owner role (neondb_owner),
-- after 03_database/01, 03_database/02 and 04_queries/01.
-- The three roles are NOLOGIN group roles. Real application login roles can be
-- created separately and granted one of these group roles. No passwords belong here.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_receptionist') THEN
        EXECUTE 'CREATE ROLE vetcare_receptionist NOLOGIN INHERIT';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_veterinarian') THEN
        EXECUTE 'CREATE ROLE vetcare_veterinarian NOLOGIN INHERIT';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_accountant') THEN
        EXECUTE 'CREATE ROLE vetcare_accountant NOLOGIN INHERIT';
    END IF;
END;
$$;

-- Cloud note: on a managed service the administrator (neondb_owner) is not a
-- superuser, so it may not set the SUPERUSER, REPLICATION or BYPASSRLS attributes
-- (the ALTER ROLE statements of the local Part E script fail there).
-- CREATE ROLE already gives NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION
-- NOBYPASSRLS by default; the verification query at the end proves it.

-- Explicit right to connect to the cloud database.
DO $$
BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO vetcare_receptionist, vetcare_veterinarian, vetcare_accountant',
                   current_database());
END;
$$;

-- Remove broad default access before granting only what each profile needs.
REVOKE ALL ON SCHEMA vetcare FROM PUBLIC;
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA vetcare FROM PUBLIC;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA vetcare FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION vetcare.fn_invoice_balance(integer) FROM PUBLIC;

REVOKE ALL ON SCHEMA vetcare FROM vetcare_receptionist, vetcare_veterinarian, vetcare_accountant;
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA vetcare FROM vetcare_receptionist, vetcare_veterinarian, vetcare_accountant;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA vetcare FROM vetcare_receptionist, vetcare_veterinarian, vetcare_accountant;
REVOKE EXECUTE ON FUNCTION vetcare.fn_invoice_balance(integer)
    FROM vetcare_receptionist, vetcare_veterinarian, vetcare_accountant;

GRANT USAGE ON SCHEMA vetcare TO
    vetcare_receptionist, vetcare_veterinarian, vetcare_accountant;

-- Receptionist: manage client/animal registration and appointment scheduling.
-- Cannot access payment rows or clinical records, and cannot complete appointments.
GRANT SELECT ON TABLE
    vetcare.owner, vetcare.animal, vetcare.veterinarian, vetcare.appointment
TO vetcare_receptionist;
GRANT INSERT ON TABLE
    vetcare.owner, vetcare.animal, vetcare.appointment
TO vetcare_receptionist;
GRANT UPDATE (full_name, phone, email, address)
    ON TABLE vetcare.owner TO vetcare_receptionist;
GRANT UPDATE (name, species, breed, birth_date)
    ON TABLE vetcare.animal TO vetcare_receptionist;
GRANT UPDATE (scheduled_at, reason)
    ON TABLE vetcare.appointment TO vetcare_receptionist;
GRANT SELECT ON TABLE vetcare.vw_invoice_balance TO vetcare_receptionist;
GRANT EXECUTE ON FUNCTION vetcare.fn_invoice_balance(integer) TO vetcare_receptionist;
GRANT USAGE, SELECT ON SEQUENCE
    vetcare.owner_owner_id_seq,
    vetcare.animal_animal_id_seq,
    vetcare.appointment_appointment_id_seq
TO vetcare_receptionist;

-- Veterinarian: read clinical/scheduling data and maintain clinical records.
-- Cannot access invoices, invoice lines or payments.
GRANT SELECT ON TABLE
    vetcare.owner, vetcare.animal, vetcare.veterinarian, vetcare.appointment,
    vetcare.medical_record, vetcare.diagnosis, vetcare.treatment,
    vetcare.medication, vetcare.treatment_medication
TO vetcare_veterinarian;
GRANT INSERT ON TABLE
    vetcare.medical_record, vetcare.diagnosis, vetcare.treatment,
    vetcare.treatment_medication
TO vetcare_veterinarian;
GRANT UPDATE (status) ON TABLE vetcare.appointment TO vetcare_veterinarian;
GRANT UPDATE (clinical_notes) ON TABLE vetcare.medical_record TO vetcare_veterinarian;
GRANT USAGE, SELECT ON SEQUENCE
    vetcare.medical_record_record_id_seq,
    vetcare.diagnosis_diagnosis_id_seq,
    vetcare.treatment_treatment_id_seq
TO vetcare_veterinarian;

-- Accountant: read financial information and register payments only.
-- Clinical notes/diagnoses/treatments remain private to clinical staff.
GRANT SELECT ON TABLE
    vetcare.owner, vetcare.animal, vetcare.appointment,
    vetcare.invoice, vetcare.invoice_line, vetcare.payment,
    vetcare.vw_invoice_balance
TO vetcare_accountant;
GRANT INSERT ON TABLE vetcare.payment TO vetcare_accountant;
GRANT EXECUTE ON FUNCTION vetcare.fn_invoice_balance(integer) TO vetcare_accountant;
GRANT USAGE, SELECT ON SEQUENCE vetcare.payment_payment_id_seq TO vetcare_accountant;

-- The payment trigger locks/updates its parent invoice row to serialize payments.
-- Run that integrity check with the function owner's rights, not the accountant's.
-- A fixed search_path prevents object-shadowing attacks in this SECURITY DEFINER function.
ALTER FUNCTION vetcare.check_invoice_balance() SECURITY DEFINER;
ALTER FUNCTION vetcare.check_invoice_balance() SET search_path TO 'pg_catalog, vetcare, pg_temp';

-- Allow the administrator running the demonstration to SET LOCAL ROLE for tests.
-- In deployment, grant each group role to the corresponding application login instead.
GRANT vetcare_receptionist, vetcare_veterinarian, vetcare_accountant TO CURRENT_USER;

COMMENT ON ROLE vetcare_receptionist IS
    'VetCare group role: client, animal and appointment administration; no clinical or payment-table access.';
COMMENT ON ROLE vetcare_veterinarian IS
    'VetCare group role: clinical records and appointment status; no financial-table access.';
COMMENT ON ROLE vetcare_accountant IS
    'VetCare group role: invoice/payment read access and payment registration; no clinical-record access.';

COMMIT;

-- Administrative verification: these are group roles, not login accounts.
SELECT rolname, rolcanlogin, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls
FROM pg_roles
WHERE rolname IN ('vetcare_receptionist', 'vetcare_veterinarian', 'vetcare_accountant')
ORDER BY rolname;

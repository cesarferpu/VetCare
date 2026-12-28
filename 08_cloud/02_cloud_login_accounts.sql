-- VetCare - Part G: login accounts for remote access
-- Run in the cloud database as the owner role (neondb_owner), after 01_cloud_roles_and_grants.sql.
--
-- The group roles (vetcare_receptionist, vetcare_veterinarian, vetcare_accountant) cannot log in.
-- These LOGIN accounts are used for the separate remote-session tests. Each account is a member
-- of exactly one group role and therefore inherits only that profile's privileges.
-- The Tkinter demonstration uses one connection account with membership in all three group roles,
-- because its profile selector applies SET LOCAL ROLE for each operation.
--
-- The accounts are created WITHOUT a password, so nobody can log in with them yet.
-- Set each password once, interactively, and never save it in a file or in Git:
--   ALTER ROLE vetcare_reception_login PASSWORD '<typed once, not saved>';
-- (in psql the safer \password vetcare_reception_login asks for it without echoing).
-- The accounts are created in SQL, not in the Neon console, so that they are not
-- members of neon_superuser and keep only the privileges of their group role.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_reception_login') THEN
        EXECUTE 'CREATE ROLE vetcare_reception_login LOGIN INHERIT CONNECTION LIMIT 5';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_vet_login') THEN
        EXECUTE 'CREATE ROLE vetcare_vet_login LOGIN INHERIT CONNECTION LIMIT 5';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'vetcare_accounting_login') THEN
        EXECUTE 'CREATE ROLE vetcare_accounting_login LOGIN INHERIT CONNECTION LIMIT 5';
    END IF;
END;
$$;

GRANT vetcare_receptionist TO vetcare_reception_login;
GRANT vetcare_veterinarian TO vetcare_vet_login;
GRANT vetcare_accountant   TO vetcare_accounting_login;

COMMENT ON ROLE vetcare_reception_login  IS 'VetCare login account: receptionist profile only.';
COMMENT ON ROLE vetcare_vet_login        IS 'VetCare login account: veterinarian profile only.';
COMMENT ON ROLE vetcare_accounting_login IS 'VetCare login account: accountant profile only.';

COMMIT;

-- Verification: login accounts, their attributes and their single group role.
SELECT r.rolname   AS login_account,
       r.rolcanlogin,
       r.rolsuper,
       r.rolcreatedb,
       r.rolcreaterole,
       r.rolconnlimit,
       string_agg(g.rolname, ', ') AS member_of
FROM pg_roles r
LEFT JOIN pg_auth_members m ON m.member = r.oid
LEFT JOIN pg_roles g        ON g.oid = m.roleid
WHERE r.rolname IN ('vetcare_reception_login', 'vetcare_vet_login', 'vetcare_accounting_login')
GROUP BY r.rolname, r.rolcanlogin, r.rolsuper, r.rolcreatedb, r.rolcreaterole, r.rolconnlimit
ORDER BY r.rolname;

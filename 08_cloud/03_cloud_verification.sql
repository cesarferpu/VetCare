-- VetCare - Part G: verification of the cloud deployment
-- Run in the cloud database as the owner role (neondb_owner) after scripts 01 and 02.
-- Read-only: it changes nothing.

-- 1) Where are we connected? (server version, database, user, server address)
SELECT version()            AS server_version,
       current_database()   AS database,
       current_user         AS connected_as,
       inet_server_addr()   AS server_address,
       now()                AS checked_at;

-- 2) Same data as the local seed (Part B): actual vs expected row counts.
WITH counts(table_name, actual, expected) AS (
    SELECT 'owner',                (SELECT count(*) FROM vetcare.owner),                6 UNION ALL
    SELECT 'animal',               (SELECT count(*) FROM vetcare.animal),               7 UNION ALL
    SELECT 'veterinarian',         (SELECT count(*) FROM vetcare.veterinarian),         3 UNION ALL
    SELECT 'appointment',          (SELECT count(*) FROM vetcare.appointment),         10 UNION ALL
    SELECT 'medical_record',       (SELECT count(*) FROM vetcare.medical_record),       5 UNION ALL
    SELECT 'diagnosis',            (SELECT count(*) FROM vetcare.diagnosis),            6 UNION ALL
    SELECT 'treatment',            (SELECT count(*) FROM vetcare.treatment),            5 UNION ALL
    SELECT 'medication',           (SELECT count(*) FROM vetcare.medication),           5 UNION ALL
    SELECT 'treatment_medication', (SELECT count(*) FROM vetcare.treatment_medication), 4 UNION ALL
    SELECT 'invoice',              (SELECT count(*) FROM vetcare.invoice),              4 UNION ALL
    SELECT 'invoice_line',         (SELECT count(*) FROM vetcare.invoice_line),         7 UNION ALL
    SELECT 'payment',              (SELECT count(*) FROM vetcare.payment),              4
)
SELECT table_name, actual, expected,
       CASE WHEN actual = expected THEN 'OK' ELSE 'DIFFERENT' END AS status
FROM counts
ORDER BY table_name;

-- 3) Database objects deployed in the vetcare schema.
SELECT 'tables' AS object_type, count(*) AS n
FROM information_schema.tables
WHERE table_schema = 'vetcare' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'views', count(*)
FROM information_schema.views
WHERE table_schema = 'vetcare'
UNION ALL
SELECT 'functions', count(*)
FROM pg_proc
WHERE pronamespace = 'vetcare'::regnamespace
UNION ALL
SELECT 'triggers', count(*)
FROM pg_trigger
WHERE NOT tgisinternal
  AND tgrelid IN (SELECT oid FROM pg_class WHERE relnamespace = 'vetcare'::regnamespace);

-- 4) Access roles in the cloud: group roles and login accounts.
SELECT rolname, rolcanlogin, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls
FROM pg_roles
WHERE rolname LIKE 'vetcare\_%'
ORDER BY rolcanlogin, rolname;

-- 5) Privilege matrix of the login accounts (inherited from their group role).
SELECT login,
       has_table_privilege(login, 'vetcare.owner',          'SELECT') AS owner_select,
       has_table_privilege(login, 'vetcare.owner',          'INSERT') AS owner_insert,
       has_table_privilege(login, 'vetcare.owner',          'DELETE') AS owner_delete,
       has_table_privilege(login, 'vetcare.medical_record', 'SELECT') AS medical_select,
       has_table_privilege(login, 'vetcare.diagnosis',      'INSERT') AS diagnosis_insert,
       has_table_privilege(login, 'vetcare.invoice',        'SELECT') AS invoice_select,
       has_table_privilege(login, 'vetcare.payment',        'INSERT') AS payment_insert
FROM (VALUES ('vetcare_reception_login'),
             ('vetcare_vet_login'),
             ('vetcare_accounting_login')) AS l(login)
ORDER BY login;

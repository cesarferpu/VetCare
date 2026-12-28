# Part E - Security

This component implements three database access profiles, applies least privilege, tests allowed and denied operations, and demonstrates a controlled SQL injection attempt and its prevention.

## 1. Profiles and privileges

The project uses three PostgreSQL `NOLOGIN` group roles. They do not contain passwords and are not intended to be used as application login accounts directly. In deployment, create a separate login for each staff member/application and grant it the corresponding group role.

| Capability | Receptionist | Veterinarian | Accountant |
|---|---:|---:|---:|
| Read owners, animals and appointments | Yes | Yes | Limited read for billing |
| Register owners and animals | Yes | No | No |
| Schedule/reschedule appointments | Yes | No | No |
| Mark appointments completed | No | Yes | No |
| Read/write medical records, diagnoses and treatments | No | Yes | No |
| Read invoices, invoice lines and payments | Balance view only | No | Yes |
| Register payments | No | No | Yes |
| Read the invoice-balance view | Yes | No | Yes |

No profile receives `SUPERUSER`, `CREATEDB`, `CREATEROLE`, table ownership, or broad `ALL PRIVILEGES` grants. No profile receives `DELETE` privileges. Column-level `UPDATE` grants restrict which fields can be changed.

The accountant can insert a payment without receiving direct `UPDATE` permission on the invoice table. The existing payment-integrity trigger must lock the parent invoice while checking the balance. Its trigger function is therefore marked `SECURITY DEFINER` with a fixed `search_path` (`pg_catalog, vetcare`), so the check can safely perform its internal update without giving the accountant wider table privileges.

## 2. Execution order

Run the following in the same PostgreSQL database used for Parts B-D:

1. `06_security/01_create_roles_and_grants.sql` - run as the database administrator (for example, `postgres`). It creates/updates the three group roles and grants privileges.
2. `09_tests/04_security_tests.sql` - run as the same administrator. It temporarily switches to each role, tests permitted and denied operations, and rolls back all test inserts.
3. `06_security/02_sql_injection_demo.sql` - demonstrates unsafe string concatenation versus a parameterized query. It only counts rows and rolls back its transaction.

The role setup script requires a database administrator with permission to create roles and grant memberships. The tests use `SET LOCAL ROLE`, so run them from that administrator session. If the current database user is not allowed to administer roles, ask the database administrator to run the setup script.

## 3. Test results

`04_security_tests.sql` should print seven `PASS` notices:

- Receptionist can register an owner.
- Receptionist cannot read payments.
- Receptionist cannot register payments.
- Veterinarian can add a diagnosis.
- Veterinarian cannot read invoices.
- Accountant can register a payment.
- Accountant cannot read medical records.

`02_sql_injection_demo.sql` should show that the crafted input makes the unsafe concatenated query count all owners, while the parameterized query returns zero matches. It should finish with:

`PASS: parameterized query treats the input as data, not SQL code`

The test transactions are rolled back. Identity sequence values may still advance after rollback; this is normal PostgreSQL behaviour.

## 4. SQL injection and application code

The unsafe example builds SQL by concatenating the input into the query text. The crafted value `x' OR '1'='1' --` changes the predicate into a condition that is always true.

The safe example uses a bind parameter (`$1`) and `EXECUTE ... USING`. PostgreSQL treats the supplied text as a value, so quote characters and SQL keywords inside it cannot change the query structure.

In an application using Python DB-API/psycopg, the same principle is:

```python
cursor.execute(
    "SELECT owner_id, full_name FROM vetcare.owner WHERE full_name = %s",
    (name,)
)
```

Do not use f-strings, `%` formatting, or string concatenation to place user input into SQL statements.

## 5. Implementation notes

The three `NOLOGIN` roles represent the receptionist, veterinarian and accountant profiles. Separate `LOGIN` accounts can inherit one of these roles, as shown in the cloud deployment. The permission tests check both allowed operations and operations that PostgreSQL rejects.

The SQL injection example uses a controlled input and only counts rows. It does not expose or modify owner data. Parameterized queries keep user input separate from the SQL command.

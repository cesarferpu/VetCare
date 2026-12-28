# Part G - Cloud Deployment

This component deploys the VetCare database (Parts B, C and E) on a managed cloud PostgreSQL service, demonstrates remote connections with the project's access roles, and documents the configuration without any secrets.

**No password, token or connection string with credentials is stored in this repository.** Endpoint host names are not secrets; passwords are never written here. Values written as `<...>` are placeholders and must be replaced with local configuration values.

## 1. Service and configuration

| Item | Value |
|---|---|
| Provider / plan | Neon serverless PostgreSQL, Free plan |
| Project name | `vetcare` |
| Region | AWS Europe Central 1 (Frankfurt, `eu-central-1`) |
| PostgreSQL version | PostgreSQL 18.7 (same major version as the local server, PostgreSQL 18) |
| Database | `neondb` |
| Owner / administrator role | `neondb_owner` (administration and the current single-connection desktop demonstration) |
| Direct endpoint (administration, scripts) | `ep-still-recipe-bgp5pm2l.c-9.eu-central-1.aws.neon.tech` |
| Pooled endpoint (application traffic) | `ep-still-recipe-bgp5pm2l-pooler.c-9.eu-central-1.aws.neon.tech` |
| Port | `5432` |
| TLS | `sslmode=require` (encrypted; Neon refuses connections without TLS) |
| Group roles (NOLOGIN) | `vetcare_receptionist`, `vetcare_veterinarian`, `vetcare_accountant` |
| Login accounts | `vetcare_reception_login`, `vetcare_vet_login`, `vetcare_accounting_login` |

`.env.example` shows the variables an application needs. Copy it to `.env`, fill it in locally and never commit it (`.env` is listed in `.gitignore`).

## 2. Files

| File | Run as | Purpose |
|---|---|---|
| `01_cloud_roles_and_grants.sql` | `neondb_owner` | Same group roles and privileges as Part E, adapted for a managed service (see section 5) |
| `02_cloud_login_accounts.sql` | `neondb_owner` | One LOGIN account per profile, each a member of one group role; created without a password |
| `03_cloud_verification.sql` | `neondb_owner` | Server/version, row counts vs. seed (all `OK`), deployed objects, roles, privilege matrix |
| `04a_session_receptionist.sql` | `vetcare_reception_login` | Real remote login: permitted read/insert, denied payment/clinical access and DELETE |
| `04b_session_veterinarian.sql` | `vetcare_vet_login` | Real remote login: permitted clinical work, denied invoices, owner registration and DELETE |
| `04c_session_accountant.sql` | `vetcare_accounting_login` | Real remote login: permitted payment registration, denied clinical access, UPDATE and DELETE |
| `05_local_vs_cloud_timing.sql` | owner, local **and** cloud | Server time vs. client round-trip time, and configuration differences |
| `.env.example` | - | Connection variables with placeholders only |

## 3. Step-by-step deployment

### 3.1 Create the cloud database

1. Sign in at <https://neon.com> (free plan) and create a project named `vetcare`.
2. Choose PostgreSQL **18** (the same major version used locally) and a region in the EU, close to Portugal (for example Frankfurt).
3. Open **Connect**, turn **Connection pooling off** to obtain the **direct** endpoint and copy the connection details. Keep the password in a password manager, not in a file of the repository.

### 3.2 Connect from DBeaver as the administrator

1. *Database → New Database Connection → PostgreSQL*.
2. **Main**: Host = direct endpoint, Port `5432`, Database `neondb`, Username `neondb_owner`, Password typed in the dialog.
3. **SSL** tab: tick *Use SSL*, *SSL mode* = `require`.
4. *Test Connection* must show `Connected` and the server version.

### 3.3 Load the project database

In an SQL editor bound to the cloud connection (the editor tab must show `<neondb>`), execute each script as a whole (*Execute script*, Alt+X):

1. `03_database/01_create_schema.sql`
2. `03_database/02_seed_data.sql`
3. `04_queries/01_database_objects.sql`
4. `08_cloud/01_cloud_roles_and_grants.sql`
5. `08_cloud/02_cloud_login_accounts.sql`

### 3.4 Set the passwords of the login accounts (not saved anywhere)

In a new, unsaved editor on the owner connection, run once for each account and close the editor without saving:

```sql
ALTER ROLE vetcare_reception_login  PASSWORD '<strong password typed here>';
ALTER ROLE vetcare_vet_login        PASSWORD '<strong password typed here>';
ALTER ROLE vetcare_accounting_login PASSWORD '<strong password typed here>';
```

In psql, `\password vetcare_reception_login` is safer, because the password is not echoed and does not appear in the command history. Never take a screenshot of these statements.

The login accounts are created with SQL rather than in the Neon console on purpose: roles created in the console, CLI or API become members of `neon_superuser` (CREATEDB, CREATEROLE and read/write access to all data), which would give them far more than their profile needs. Roles created with SQL only receive the privileges granted to them explicitly.

### 3.5 Verify the deployment

Run `08_cloud/03_cloud_verification.sql` on the owner connection. Expected:

- 12 tables with the seed row counts, every row `OK`;
- 12 tables, 1 view, the project functions and triggers;
- 3 NOLOGIN group roles and 3 LOGIN accounts, none with SUPERUSER, CREATEDB, CREATEROLE, REPLICATION or BYPASSRLS;
- a privilege matrix that matches the Part E table (for example, only the receptionist inserts owners, only the veterinarian reads medical records, only the accountant inserts payments, nobody deletes owners).

### 3.6 Demonstrate remote connections with the access roles

Create three more DBeaver connections, identical to 3.2 except for the username and password: `vetcare_reception_login`, `vetcare_vet_login`, `vetcare_accounting_login`. Rename them in the navigator (for example `neon_reception`, `neon_vet`, `neon_accounting`).

Run each session script on its own connection:

| Script | Connection | Expected result |
|---|---|---|
| `04a_session_receptionist.sql` | `vetcare_reception_login` | `session_user` = the login; owners/animals listed; 4 `PASS` notices |
| `04b_session_veterinarian.sql` | `vetcare_vet_login` | completed appointments with clinical notes; 4 `PASS` notices |
| `04c_session_accountant.sql` | `vetcare_accounting_login` | invoice balances (60.00 outstanding on invoice 3); 4 `PASS` notices |

Unlike the Part E tests, these scripts use no `SET ROLE`: the privileges come from a real remote login, exactly as an application would connect. All test rows are rolled back.

The Part E test file `09_tests/04_security_tests.sql` also runs unchanged on the owner connection in the cloud (7 `PASS` notices), because `01_cloud_roles_and_grants.sql` grants the group roles to the administrator for `SET LOCAL ROLE`.

### 3.7 Compare local and cloud

Run `05_local_vs_cloud_timing.sql` on both databases. The measured comparison is summarised in Section 6.

## 4. Deployment verification

The cloud verification script checks the PostgreSQL server version, database name, connection account, the row counts of the twelve tables, the deployed views/functions/triggers, and the group-role and login-account attributes. The recorded run on 26 December 2026 returned `OK` for all twelve table counts.

The three profile-specific login accounts were tested through separate DBeaver connections. Each session produced four `PASS` notices. The receptionist account was also denied access to `vetcare.payment`, as expected from the privilege configuration.

## 5. Adaptation of the Part E script for the cloud

On Neon the administrator `neondb_owner` is **not** a PostgreSQL superuser. PostgreSQL only lets a superuser change the `SUPERUSER` attribute, and only roles that themselves have `REPLICATION`/`BYPASSRLS` change those attributes. The local Part E script runs `ALTER ROLE ... NOSUPERUSER ... NOREPLICATION NOBYPASSRLS`, which fails with `permission denied to alter role` under a non-superuser administrator and aborts the whole transaction.

`01_cloud_roles_and_grants.sql` therefore keeps every `GRANT`/`REVOKE` of Part E identical and only replaces that `ALTER ROLE` block: `CREATE ROLE` already creates roles with `NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS` by default, and the verification query at the end of the script shows those attributes. It also adds an explicit `GRANT CONNECT` on the cloud database for the three profiles.

## 6. Local vs. cloud environment

| Aspect | Local PostgreSQL | Cloud (Neon) |
|---|---|---|
| Location and access | `localhost:5432`, only on the developer's computer | Public DNS endpoint reachable from the Internet; TLS required |
| Administrator | `postgres` superuser | `neondb_owner`, not a superuser (section 5) |
| Who maintains it | the team: installation, updates, backups | provider: hardware, OS, PostgreSQL patching, storage; the team: schema, roles, data, secrets |
| Network latency | negligible | every statement makes a network round-trip (measure below) |
| Availability | only while the computer is on | always reachable; on the free plan the compute suspends when idle and the first query after a pause is slower (cold start) |
| Connections | direct | direct endpoint for administration and stateful work; pooled endpoint (PgBouncer) for many short application connections |
| Backups / history | manual `pg_dump` | provider history/branches within the plan's restore window, plus `pg_dump` by the team |
| Cost | none | free within the plan limits (storage, compute hours); paid above them |

Measured with `05_local_vs_cloud_timing.sql` on 26 December 2026 (local PostgreSQL 18 on our laptop and Neon in Frankfurt, accessed from Portugal):

| Measure | Local | Cloud |
|---|---|---|
| `Execution Time` of the EXPLAIN ANALYZE query (server side) | 0.135 ms | 0.165 ms |
| Time shown by DBeaver for `SELECT count(*) FROM vetcare.owner` (includes network) | 1 ms (0.001 s) | 54 ms (0.054 s) |

Interpretation: the server-side execution time is almost the same (0.135 ms vs. 0.165 ms), because the data set is small and both servers choose the same plan. The time shown by DBeaver is much higher for Neon (1 ms locally and 54 ms in the cloud). Most of this difference comes from the network round-trip between Portugal and Frankfurt, including TLS, rather than from PostgreSQL query execution. This is one reason to avoid sending many small queries when a single JOIN can retrieve the same information.

## 7. Avoiding unnecessary costs and maintenance

The deployment uses Neon's Free plan and its default auto-suspend behaviour. The local PostgreSQL database remains available as a fallback if the network or cloud service is unavailable. The Part F benchmark dataset is kept in the local database rather than loaded into Neon, which avoids unnecessary cloud storage use.

## 8. Security notes

- The three profile-specific login accounts are used for the independent remote-session tests. Each account inherits only its corresponding group role.
- The Tkinter demonstration uses one connection account that is a member of all three group roles, because the profile selector applies `SET LOCAL ROLE` for each operation. In the current setup this connection uses `neondb_owner`; this is limited to the classroom demonstration and is not a recommended production configuration.
- Passwords are kept outside the repository in a local `.env` file; `.env` and `*.dump` are excluded by `.gitignore`.
- If a password is ever exposed (for example committed by mistake), reset it immediately (`ALTER ROLE ... PASSWORD` or *Reset password* in the console) and remove it from the Git history.
- `sslmode=verify-full` (with the root CA certificate) would additionally verify the server's identity and is the recommended setting for production.

## 9. Troubleshooting

| Problem | Cause / solution |
|---|---|
| Connection timeout | The network (for example the school Wi-Fi) blocks port 5432. Use another network, such as a phone hotspot. |
| `password authentication failed` | Wrong password, or the login account has no password yet (step 3.4). |
| `permission denied to alter role` | The local Part E script was run in the cloud; use `08_cloud/01_cloud_roles_and_grants.sql` instead. |
| Scripts ran on the local database | The editor was bound to the wrong connection; the tab title must show `<neondb>`. |
| First query is slow | Normal cold start after auto-suspend. |

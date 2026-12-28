# VetCare - Veterinary Clinic Management System

LEI012 Applied Project - 2026/27 · PostgreSQL 18

Students: 260001312, 260001318 and 260001321

## Project components

- `01_model/`: requirements, business rules and ER diagram (Part A).
- `02_relational_schema/`: relational schema, functional dependencies and normalization (Part A).
- `03_database/`: schema creation and fictional seed data (Part B).
- `04_queries/`: database objects, reporting queries and basic operations (Part C).
- `05_transactions/`: COMMIT, ROLLBACK and two-session concurrency demonstration (Part D).
- `06_security/`: least-privilege roles, grants and SQL injection prevention (Part E).
- `07_optimization/`: benchmark data, before/after EXPLAIN ANALYZE plans and justified indexes (Part F).
- `08_cloud/`: cloud deployment on Neon, login accounts per profile, remote role tests and local vs. cloud comparison (Part G).
- `09_tests/`: reproducible integrity, query, transaction, security and optimization tests.
- `10_app/`: Python/Tkinter desktop application connected to PostgreSQL.

## Run the project

Use a dedicated PostgreSQL 18 database. Run the scripts in the same database and in this order:

1. `03_database/01_create_schema.sql` - creates/resets the `vetcare` schema.
2. `03_database/02_seed_data.sql` - loads fictional data.
3. `09_tests/01_integrity_tests.sql` - Part B integrity tests.
4. `04_queries/01_database_objects.sql` - creates the invoice-balance view and function.
5. `04_queries/02_queries.sql` - executes the reporting queries.
6. `04_queries/03_basic_operations.sql` - demonstrates basic data modifications.
7. `09_tests/02_query_tests.sql` - Part C query tests.
8. Follow `05_transactions/README.md` for Part D. The concurrency scripts require two independent connections and must not be executed sequentially in one session. Run `09_tests/03_transaction_tests.sql` after the concurrency demonstration and `05_transactions/06_cleanup.sql` after collecting evidence.
9. Run `06_security/01_create_roles_and_grants.sql` as a database administrator (for example, `postgres`). Then run `09_tests/04_security_tests.sql` and `06_security/02_sql_injection_demo.sql`. See `06_security/README.md` for role responsibilities and expected results.
10. For Part F, follow `07_optimization/README.md`: prepare benchmark rows, capture the BEFORE plans, create the indexes, capture the AFTER plans, run `09_tests/05_optimization_tests.sql`, and finally clean up the benchmark rows.
11. For Part G, follow `08_cloud/README.md`: create the Neon project, run the Part B/C scripts and `08_cloud/01`-`03` in the cloud database, set the login passwords interactively, then run the `04a`-`04c` session tests on one connection per login account and `05_local_vs_cloud_timing.sql` locally and in the cloud.

Each component README describes the corresponding scripts and how they are used. The desktop application in `10_app/` connects to the same database and provides the Receptionist, Veterinarian and Accountant screens.

## Security notes

The three application profiles are `NOLOGIN` group roles. Part G creates a separate login account for each profile and tests them through independent connections. The desktop demo uses one connection account with membership in all three roles so that its profile selector can use `SET LOCAL ROLE`; this is a demonstration setup, not production authentication. Never commit passwords, tokens or credential-bearing connection strings. The `.gitignore` file excludes `.env` files and database dumps.


## Desktop application

The interface is in `10_app/` and uses Python, Tkinter and Psycopg 3. Copy the root `.env.example` to `.env`, set `DATABASE_URL` to the Neon connection URI, install the packages from `10_app/requirements.txt`, and run `py 10_app/app.py` from the project root. The profile selector switches to the corresponding PostgreSQL group role for each operation.

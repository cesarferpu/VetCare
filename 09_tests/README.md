# VetCare - Test scripts

Run the tests against the same PostgreSQL database initialized with the Part B schema and seed data. Run each file in its stated order and save the actual DBeaver Output/results as evidence.

| File | Component | What it checks |
|---|---|---|
| `01_integrity_tests.sql` | B | Invalid foreign keys, missing required values, uniqueness, dates, appointments, medical records, payments, invoice rules and owner deletion protection. It also demonstrates a valid partial payment inside a transaction that is rolled back. |
| `02_query_tests.sql` | C | Invoice-balance view and function results for paid, partially paid, unpaid and nonexistent invoices. |
| `03_transaction_tests.sql` | D | Final invoice balance, committed invoice lines, and absence of rolled-back/rejected payments after the two-session demonstration. |
| `04_security_tests.sql` | E | Permitted and denied operations for receptionist, veterinarian and accountant roles. Test inserts are rolled back. |
| `05_optimization_tests.sql` | F | Benchmark row counts, expected query results, and existence of the three optimization indexes. Run before benchmark cleanup. |

The optimization checks require the benchmark setup and indexes from `07_optimization/`; run them before `07_optimization/05_cleanup_benchmark_data.sql`.

The security role setup must be run first: `06_security/01_create_roles_and_grants.sql`. The SQL injection demonstration is in `06_security/02_sql_injection_demo.sql` and is separate from the permission tests.

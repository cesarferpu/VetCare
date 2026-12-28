# VetCare - Part F: Query Optimization

PostgreSQL 18 · LEI012 Applied Project

## Objective

Compare three relevant VetCare queries before and after adding justified indexes. The scripts use `EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)` so the report can discuss actual execution time, actual rows, plan nodes, and shared buffer activity.

## Important: benchmark rows

The normal seed dataset is intentionally small. On a tiny table PostgreSQL can correctly prefer a sequential scan even when an index exists. To make the experiment meaningful and reproducible, the setup script creates fictional benchmark rows in the existing VetCare tables:

- 5,000 benchmark owners;
- 20,000 benchmark animals;
- 20,000 benchmark scheduled appointments;
- 5,000 completed benchmark appointments, each with an invoice, one line, and one payment.

Every generated row is tagged with `OPT_BENCH_` in its owner/animal name or appointment reason. The scripts do not delete the original seed records. Run the cleanup script after collecting evidence. It removes only the tagged benchmark records and intentionally keeps the three useful indexes.

## Execution order

Run the scripts in the same PostgreSQL database that already contains the VetCare schema and seed data. Use the database owner (for example, `postgres`) for setup and index creation.

1. `01_prepare_benchmark_data.sql` - removes leftovers from a previous benchmark, drops only the three indexes used in this experiment, creates benchmark rows, and runs `ANALYZE`.
2. `02_explain_before_indexes.sql` - execute and save the three baseline plans.
3. `03_create_indexes.sql` - creates the three proposed indexes and refreshes statistics.
4. `04_explain_after_indexes.sql` - execute the same three queries and save the resulting plans.
5. `../09_tests/05_optimization_tests.sql` - validates benchmark row counts, query results, and index existence.
6. `05_cleanup_benchmark_data.sql` - run only after collecting the plans and test evidence. It removes the benchmark rows and keeps the indexes.

Do not run the BEFORE and AFTER scripts in the opposite order. The setup script drops the three experiment indexes to ensure that the baseline is genuinely measured without them.

## Queries and index rationale

### Query 1 - animals belonging to an owner

Workload: a receptionist opens an owner's record and retrieves their animals, ordered by animal identifier.

Index: `vetcare.animal (owner_id, animal_id) INCLUDE (name, species)`.

Expected plan change: a sequential scan of `animal` should be replaced by an index scan (or index-only scan where visibility permits) for the selected owner. The index starts with the foreign key used by the filter, includes the ordering key, and covers the displayed attributes.

### Query 2 - scheduled appointments in a time range

Workload: a receptionist searches scheduled appointments in a selected date/time interval.

Index: `vetcare.appointment (scheduled_at, appointment_id) INCLUDE (animal_id, veterinarian_id, reason) WHERE status = 'SCHEDULED'`.

Expected plan change: a sequential scan should be replaced by an index or bitmap index scan for the narrow date range. The partial predicate avoids storing cancelled/completed appointments in this index, and the index ordering matches the query ordering.

### Query 3 - payments for one invoice

Workload: the system calculates the amount paid for an invoice.

Index: `vetcare.payment (invoice_id) INCLUDE (amount)`.

Expected plan change: a sequential scan of `payment` should be replaced by an index scan (or index-only scan where visibility permits) for the selected invoice. The included amount can cover the aggregate input without reading every payment row.

## How to compare the plans

For each query, compare BEFORE and AFTER:

- **Plan node:** `Seq Scan` versus `Index Scan`, `Bitmap Index Scan`, or `Index Only Scan`.
- **Actual Rows:** how many rows were returned by each node.
- **Buffers:** shared blocks hit/read; fewer blocks generally indicate less table work.
- **Execution Time:** compare the reported total execution time. Small differences can be noise, so focus on the plan shape and buffer activity as well.

Do not copy example timings from another machine. Record the values displayed by your own PostgreSQL instance. Planner choices can vary by PostgreSQL version, hardware, cache state, and statistics. If PostgreSQL still chooses a sequential scan, keep the real output and explain why it considers that cheaper; do not force `enable_seqscan = off` and present that as a natural planner decision.

## Benefits and trade-offs

- The indexes reduce the amount of data PostgreSQL needs to inspect for selective lookups.
- The appointment index is partial, so it is smaller than a full index over every appointment status.
- `INCLUDE` can allow index-only access when PostgreSQL's visibility map permits it; it makes the index larger than a key-only index.
- Every extra index consumes disk space and must be maintained on INSERT, UPDATE, and DELETE, increasing write cost.
- Indexes are most useful for selective filters. A sequential scan can remain cheaper when a query returns a large proportion of a table.
- The benchmark data is deliberately larger than the seed data to make the plan comparison observable; it must be removed after the experiment.

## Outputs

The BEFORE and AFTER scripts display the execution plans and timing/buffer information returned by PostgreSQL. The index script lists the three indexes it creates, and the optimization test script checks the benchmark row counts, query results and index definitions. The exact plan and timings depend on the PostgreSQL instance, statistics and cache state.

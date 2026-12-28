# Part B - PostgreSQL Implementation

This part implements the 12 tables defined in Part A. All data is stored in the vetcare schema. The scripts use PostgreSQL 18 and do not require additional extensions.

## How to run

1. Open DBeaver and connect to a PostgreSQL 18 server.
2. Create an empty database named vetcare (or use another dedicated project database).
3. Connect to that database. Open 01_create_schema.sql and execute the whole SQL script (not just one statement).
4. Open 02_seed_data.sql and execute the whole script in the same database.
5. Refresh the database navigator. The vetcare schema should contain 12 tables.
6. Run ../09_tests/01_integrity_tests.sql. Check the row counts, notices and query results.

The first script drops and recreates the vetcare schema. Do not execute it against a database containing project data that must be kept. To restart the local demo, run both scripts again in order. The seed script is intended for a freshly created schema, not for repeated execution by itself.

## Implementation choices

- Integer identity columns generate identifiers automatically.
- Primary keys identify rows. Foreign keys ensure that referenced rows exist. ON DELETE RESTRICT prevents deleting referenced information accidentally.
- NOT NULL and CHECK enforce required values, valid states and positive amounts. Unique constraints prevent duplicate licenses and multiple invoices or records for the same appointment.
- A medication is identified by its name, form and strength together. This allows different presentations of the same medicine, as shown in the Part A diagram.
- Appointments have fixed 30-minute slots. Two partial unique indexes prevent double booking for the same veterinarian or animal. Cancelled appointments do not reserve a slot.
- Clinical records and invoices are only associated with completed appointments. Completed appointments cannot be reopened or reassigned. Ownership transfers are outside the project scope.
- Invoice totals are calculated from the invoice lines rather than stored separately. Payments can be partial but cannot exceed the invoice total.
- An invoice and its first line must be created in the same transaction. The database checks that at least one line exists at the end of the transaction.
- The supported payment methods are CASH, CARD and TRANSFER.

## Why a few triggers are necessary

Most integrity rules use ordinary constraints. A CHECK cannot safely compare values across multiple tables. The triggers check the appointment status, validate birth dates, and enforce billing rules. The billing trigger updates the parent invoice without changing its business values to serialize changes to the same invoice. This avoids two simultaneous payments independently accepting the same remaining balance. The concurrency behavior will be demonstrated with two sessions in Part D. The application roles must receive the permissions needed by the triggers (or use narrowly controlled routines) in Part E.

The invoice-line check is deferred until the end of the transaction so the invoice header can be created before its lines. The test file also demonstrates why invalid operations fail. These are integrity mechanisms; application functions, views and reporting queries will be developed in Part C.

## Test data and expected results

All people, contact details and medication labels are fictional examples. The seed includes a customer with no animals, animals with no appointments, cancelled and scheduled appointments, a completed appointment without an invoice, unused medicines and invoices with different payment states.

- 6 owners
- 7 animals
- 3 veterinarians
- 10 appointments
- 5 medical records
- 6 diagnoses
- 5 treatments
- 5 medications
- 4 treatment-medication links
- 4 invoices
- 7 invoice lines
- 4 payments

Invoice 1: total 50.00, paid 50.00, balance 0.00.
Invoice 2: total 50.00, paid 15.00, balance 35.00.
Invoice 3: total 60.00, paid 0.00, balance 60.00.
Invoice 4: total 25.00, paid 25.00, balance 0.00.

These values are calculated from the seed data and can be used to check the database output. The tests roll back their data changes, although identity sequences may advance, which is normal PostgreSQL behaviour.

A larger dataset for performance experiments will be introduced in Part F.

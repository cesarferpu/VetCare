# Part C - SQL and Database Programming

The aim of this part is to use the database created in Part B to retrieve information and perform basic operations in the veterinary clinic. No new tables are needed.

## How to run

Use the same PostgreSQL database as in Part B. If it has not been initialized, run 03_database/01_create_schema.sql and 03_database/02_seed_data.sql first. Do not recreate the schema if you need to keep existing data.

1. Run 01_database_objects.sql to create the view and function.
2. Run 02_queries.sql to display the query results.
3. Run 03_basic_operations.sql to demonstrate INSERT, UPDATE and DELETE. The changes are rolled back; the identity sequence may still advance.
4. Run 09_tests/02_query_tests.sql to check the invoice view and function against the original seed data.

The queries are grouped by their main use. Q7 is a management report that requires access to veterinarian data; Q8-Q10 use the financial and reference-data permissions granted to the accountant role. The profile permissions are defined in Part E.

## Queries and expected results

The results below are calculated from the original Part B seed data. They provide reference values for checking the output after the queries are executed. Dates are fixed to the seed data so the examples remain reproducible.

### Q1 - Owners and animals (Receptionist)

Lists all owners and their animals. LEFT JOIN also includes owners who have no animals.

Expected: 8 rows. Owner 1 has Luna and Milo. Owner 5 has Snow and Kiko. Owner 6 (Luis Ferreira) appears with NULL animal fields.

### Q2 - Scheduled appointments (Receptionist)

Lists scheduled appointments between 5 January and 6 January 2027, including the animal and veterinarian names. Uses JOIN and WHERE.

Expected: appointments 6, 7, 9 and 10, in chronological order. Cancelled appointment 8 is not included. Time display may depend on the session time zone.

### Q3 - Outstanding invoices (Receptionist)

Shows unpaid balances and owner contact details so the receptionist can follow up on payments. Uses the invoice balance view and JOIN.

Expected:
- Invoice 3, Bruno Costa: total 60.00, paid 0.00, balance 60.00.
- Invoice 2, Ana Silva: total 50.00, paid 15.00, balance 35.00.

### Q4 - Medical history (Veterinarian)

Lists clinical notes and diagnoses for animal 3 (Max). LEFT JOIN keeps medical records even if no diagnosis has been added.

Expected: 2 rows for appointment 3, with diagnoses Skin irritation and Dry skin.

### Q5 - Treatments and medications (Veterinarian)

Lists the treatments and medication details for animal 3. LEFT JOIN keeps treatments without a prescription.

Expected: 3 rows. Treatment 3 (Skin care plan) uses Demo Medicine B and Demo Medicine C. Treatment 4 (Monitoring plan) uses Demo Medicine A, Tablet, Low.

### Q6 - Unused medications (Veterinarian)

Uses a NOT EXISTS subquery to find medications that have not been used in any treatment.

Expected: medication 2 (Demo Medicine A, Tablet, High) and medication 5 (Demo Medicine D, Tablet, Standard).

### Q7 - Veterinarian workload (Management report)

Counts appointments per veterinarian. GROUP BY and COUNT calculate the totals. FILTER separates the statuses.

Expected (total, completed, scheduled, cancelled):
- Maria Lopes: 4, 2, 1, 1.
- Joao Santos: 3, 2, 1, 0.
- Rita Almeida: 3, 1, 2, 0.

### Q8 - Owners requiring follow-up (Accountant)

Uses UNION to combine owners who have scheduled appointments with owners who have unpaid invoices. UNION removes duplicates.

Expected: owners 1, 2, 3 and 5 (Ana Silva, Bruno Costa, Carla Dias and Eva Martins).

### Q9 - Billing summary per owner (Accountant)

Uses a Common Table Expression (CTE), written with WITH, to calculate the invoiced, paid and outstanding amounts for each owner. LEFT JOIN includes owners who have no invoices.

Expected (invoiced, paid, outstanding):
- Ana Silva: 100.00, 65.00, 35.00.
- Bruno Costa: 60.00, 0.00, 60.00.
- Carla Dias: 25.00, 25.00, 0.00.
- Daniel Sousa, Eva Martins and Luis Ferreira: 0.00, 0.00, 0.00 each.

### Q10 - Invoice balance demonstration (Accountant)

Displays the view and calls the balance function with several invoice identifiers.

Expected (invoice ID, total, paid, balance):
- 1: 50.00, 50.00, 0.00.
- 2: 50.00, 15.00, 35.00.
- 3: 60.00, 0.00, 60.00.
- 4: 25.00, 25.00, 0.00.

Function results for IDs 1, 2, 3 and -1: 0.00, 35.00, 60.00 and NULL.

## Database objects

### vw_invoice_balance

This view calculates each invoice total, total payments and remaining balance. It avoids storing calculated values in the invoice table.

Invoice lines and payments are aggregated separately before joining them. Otherwise, an invoice with two lines and two payments could produce four rows and incorrect sums. The view can be reused by reporting queries and the application.

### fn_invoice_balance(p_invoice_id)

This SQL function returns the remaining balance of a given invoice by reading the view. A fully paid invoice returns zero. An invoice that does not exist returns NULL, which distinguishes it from a fully paid invoice.

The existing Part B triggers continue to enforce integrity. No extra trigger or stored procedure is needed for these queries.

## Basic data operations

The operations script inserts a temporary owner, updates the owner's phone and deletes the temporary row. It also updates the reason of appointment 6 and rolls back the changes. The final SELECT should show the original reason, Follow-up consultation. The INSERT uses RETURNING to obtain the generated owner ID. The operations are only examples; the real multi-step transactional workflow and concurrency demonstration will be developed in Part D.

## Query tests

The file 09_tests/02_query_tests.sql performs seven automatic checks:

- The view returns four invoices.
- All four invoice totals, paid amounts, balances and owner IDs match the seed data.
- A fully paid invoice has zero balance.
- A partially paid invoice has a balance of 35.00.
- An unpaid invoice has a balance of 60.00.
- A nonexistent invoice returns NULL.
- The total outstanding amount is 95.00.

The test script performs seven checks against the original seed data and prints a PASS notice for each successful check. The expected values in this README are reference values; the test output is produced by PostgreSQL when the script is run.

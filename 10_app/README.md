# VetCare — Desktop application

Simple English-language application for the LEI012 project. It uses Python, Tkinter and Psycopg 3. PostgreSQL remains the source of truth. No new tables, schema changes, seed scripts or benchmark data are needed.

## Setup (Windows)

1. Install Python 3.11 or newer (including Tcl/Tk, enabled by default in the standard Windows installer).
2. Copy the `10_app` directory into the existing `VetCare` project root. Do not replace Parts A–G.
3. Open your Neon project, choose Connect, disable connection pooling and copy the direct PostgreSQL connection URI for the same database/branch used in Part G. Use the existing database owner or demo login that can SET ROLE to all three group roles. Keep the SSL parameters included by Neon.
4. In the VetCare root, copy `.env.example` to `.env` if `.env` does not already exist. Edit `.env` to set the actual connection URI. Do not include `psql`, surrounding shell quotes or a JDBC prefix. For example (placeholder only):

   ```dotenv
   DATABASE_URL=postgresql://USER:PASSWORD@HOST/neondb?sslmode=require
   ```

   Never commit `.env` or show the URI in evidence. The existing project `.gitignore` already excludes `.env`. On Windows, ensure the filename is `.env`, not `.env.txt`.
5. Open a terminal in the VetCare root and run:

   ```powershell
   py -m pip install -r 10_app/requirements.txt
   py 10_app/app.py
   ```

   On macOS/Linux, use `python3` instead of `py`; your Python installation must have Tkinter. If a virtual environment is preferred, create and activate it before installing dependencies. If the Python launcher is unavailable on Windows, use `python` instead of `py`.

The first screen loads owners from the real database. The status bar shows the actual `current_user` returned by PostgreSQL and the number of rows retrieved. The application opens a new connection per operation and closes it after commit/rollback. Refresh after external changes. Results are limited to 500 rows to keep the interface simple.

## What the three profiles can do

| Profile | Read | Write |
| --- | --- | --- |
| Receptionist | Owners, animals with their owners, veterinarians, appointments | Register an owner, update an owner's phone, schedule an appointment |
| Veterinarian | Medical records, diagnoses, appointments | Update clinical notes, add diagnoses, update appointment status |
| Accountant | Invoice balances, payment history | Register a payment |

Select a record before opening an action to prefill the ID where applicable. Appointment dates use UTC (`YYYY-MM-DD HH:MM+00:00`). Find animal and veterinarian IDs in their respective screens before scheduling. Search owners by name. The invoice screen uses `vetcare.vw_invoice_balance` from Part C.

## Database and security design

- `app.py`: Tkinter window, table, profile selector and data-entry forms.
- `screens.py`: fixed SELECT, INSERT and UPDATE statements, form definitions and basic input checks.
- `db.py`: connection, transaction, actual role verification and parameter binding. Every operation executes `SET LOCAL ROLE` with one of the three existing PostgreSQL group roles, then runs the SQL statement. A successful connection context commits; an exception rolls back. The role does not persist beyond the transaction.
- `test_app.py`: offline input validation and GUI-routing tests using a simulated database adapter. No SQL is executed against a live database by these tests.

This is a classroom demonstration, not a production authentication system: the profile selector is not a user login. The connection account must be a member of all three group roles because each operation uses `SET LOCAL ROLE` before running its SQL statement. In the current Neon setup, the application connection uses `neondb_owner`. This account is used only to make the three-profile demonstration work from one application session; a production system should authenticate users individually and use separate restricted login accounts. The application does not grant itself permissions. All entered values are passed as `%s` parameters, not concatenated into SQL. PostgreSQL enforces foreign keys, checks, triggers, role permissions, slot conflicts and the invoice-payment invariant.

References for the implementation: https://www.psycopg.org/psycopg3/docs/basic/params.html ; https://www.psycopg.org/psycopg3/docs/basic/usage.html ; https://neon.com/docs/connect/connect-securely

## Demonstration workflow

The interface can be demonstrated through the three profiles:

- Receptionist: search owners, view animals and appointments, register an owner, update a phone number and schedule an appointment.
- Veterinarian: view medical records and diagnoses, update clinical notes, add a diagnosis and change appointment status.
- Accountant: view invoice balances and payment history, then register a payment. An attempted payment above the outstanding balance is rejected by the database trigger.

Write operations are committed to the cloud database. The demonstration uses fictional seed data; values changed for a demonstration should be restored afterwards. The original schema-reset and seed scripts should not be run against the deployed database. The SQL test scripts assume the original seed data, so changes to that data can affect their expected results.

## Offline tests

From the `10_app` directory:

```powershell
py -m unittest -v test_app
```

Five validation/configuration tests and three simulated GUI tests cover inputs, action parameter counts, screen/role switching, bound owner-search parameters and the payment form. The GUI tests require a graphical desktop. They do not prove cloud connectivity or PostgreSQL behavior; use the live checklist for that.

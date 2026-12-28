# Part D - Transactions and Concurrency

## 1. Transactional workflow

The selected workflow is creating an invoice for a completed appointment, adding the invoice lines and recording its first payment. These operations belong to the same transaction. If an operation fails, the transaction must not leave an incomplete invoice or an incorrect payment.

The demonstration uses appointment 5 from the seed data. It is completed and initially has no invoice. The example creates an invoice of 50.00 and registers a first payment of 15.00. The invoice ID is generated automatically, so the scripts find it through appointment 5 instead of assuming a fixed invoice ID.

## 2. COMMIT and ROLLBACK

Run 01_commit_workflow.sql. The invoice header, two lines and first payment are created together. The final COMMIT makes the changes permanent. The query after COMMIT should show a total of 50.00, a paid amount of 15.00 and a balance of 35.00.

Run 02_rollback_workflow.sql. It inserts another payment of 10.00. Inside the transaction the paid amount should be 25.00 and the balance 25.00. After ROLLBACK, the paid amount should return to 15.00 and the balance to 35.00. The original committed data remains.

## 3. Concurrency scenario

Two receptionists try to register a payment of 25.00 on the same invoice. Only 35.00 remains unpaid. Accepting both payments would result in a total paid amount of 65.00 for a 50.00 invoice.

Open two independent PostgreSQL connections to the same database in DBeaver. Two tabs sharing one connection are not enough. Execute SELECT pg_backend_pid(); in each connection to confirm that their backend IDs are different. Use explicit transactions with auto-commit enabled before starting, and do not let the client automatically commit between the A scripts. Keep the same connection A open for both A scripts.

Run the files in the following order:

1. Connection A: 03_session_a_start.sql. It locks the invoice with SELECT FOR UPDATE, inserts a payment of 25.00 and leaves the transaction open. Do not commit yet.
2. Connection B: 04_session_b.sql. Its first query sees the previously committed balance of 35.00. The SELECT FOR UPDATE waits because A holds the row lock. Leave B running.
3. While B waits, go back to connection A and run 05_session_a_commit.sql. This commits A's payment and releases the lock.
4. Connection B continues automatically. At READ COMMITTED isolation, the next query sees the new committed balance of 10.00. B attempts its payment of 25.00. The database trigger rejects it with a check violation. The exception block prints a PASS notice and the script rolls back.
5. After both sessions finish, run ../09_tests/03_transaction_tests.sql. It checks the committed invoice lines, the final balance and the two payments that should exist.

If a step fails or is interrupted, issue ROLLBACK on both connections before retrying or cleaning up. Never execute all the concurrency files sequentially on a single connection: the demonstration requires overlapping transactions.

## 4. Expected results

- After creating the invoice: total 50.00, paid 15.00, balance 35.00.
- Inside the rollback example: total 50.00, paid 25.00, balance 25.00.
- After rollback: total 50.00, paid 15.00, balance 35.00.
- Session A before commit: total 50.00, paid 40.00, balance 10.00 (visible to A).
- Session B before A commits: total 50.00, paid 15.00, balance 35.00 (ordinary SELECT).
- Session B lock request: waits until A commits.
- Session B after A commits: total 50.00, paid 40.00, balance 10.00.
- Session B payment attempt: expected check violation, handled by the DO block.
- Final state: total 50.00, paid 40.00, balance 10.00. Two payments (15.00 and 25.00), no rolled-back or rejected payment.

## 5. Integrity and concurrency explanation

The transaction is atomic: the invoice, lines and first payment are committed together or not at all. The foreign keys protect the relationships, the deferred constraint trigger requires at least one invoice line at commit time, and the existing payment trigger prevents the sum of payments from exceeding the invoice total. These constraints remain in the database even if the application does not validate the payment.

SELECT FOR UPDATE locks the invoice row, not the entire table. Another session requesting a conflicting lock on that invoice must wait. At READ COMMITTED, a new statement can see changes committed by other sessions. After A commits, B therefore sees the updated balance. The trigger checks the attempted payment against the current invoice total and rejects an overpayment. The existing trigger also serializes changes to invoice lines and payments by updating the parent invoice row.

Locking prevents conflicting changes from being processed at the same time. It can cause waiting, so transactions should be kept short. In a real application, an insufficient-balance error should be reported to the user. No new tables, functions or triggers are necessary for this part.

## 6. Cleanup

After collecting the results, run 06_cleanup.sql in the dedicated test database. It removes the demonstration invoice, its payments and lines, preserving the original seed rows. The expected final values are four invoices, four payments and a total outstanding amount of 95.00. Identity sequences can advance even after rollback or cleanup; this is normal in PostgreSQL.

The values above describe the expected behaviour of the scripts. The actual results depend on the PostgreSQL instance and can be checked in the DBeaver output after each transaction and in the final balance query.

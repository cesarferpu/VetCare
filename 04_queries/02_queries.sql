-- VetCare - Part C: basic and advanced queries
-- Run after 01_database_objects.sql.

-- RECEPTIONIST

-- Q1. List all owners and their animals, including owners with no animals.
SELECT o.owner_id, o.full_name, a.animal_id, a.name AS animal_name
FROM vetcare.owner o
LEFT JOIN vetcare.animal a ON a.owner_id = o.owner_id
ORDER BY o.owner_id, a.animal_id;

-- Q2. List scheduled appointments for the demo period.
-- Fixed dates keep the results reproducible; an application can use parameters.
SELECT ap.appointment_id, ap.scheduled_at, a.name AS animal_name,
       v.full_name AS veterinarian_name, ap.reason
FROM vetcare.appointment ap
JOIN vetcare.animal a ON a.animal_id = ap.animal_id
JOIN vetcare.veterinarian v ON v.veterinarian_id = ap.veterinarian_id
WHERE ap.status = 'SCHEDULED'
  AND ap.scheduled_at >= TIMESTAMPTZ '2027-01-05 00:00+00'
  AND ap.scheduled_at < TIMESTAMPTZ '2027-01-07 00:00+00'
ORDER BY ap.scheduled_at, ap.appointment_id;

-- Q3. List unpaid or partially paid invoices with owner contact details.
SELECT b.invoice_id, o.full_name, o.phone,
       b.invoice_total, b.paid_total, b.balance
FROM vetcare.vw_invoice_balance b
JOIN vetcare.owner o ON o.owner_id = b.owner_id
WHERE b.balance > 0
ORDER BY b.balance DESC, b.invoice_id;

-- VETERINARIAN

-- Q4. Medical history of animal 3, including its diagnoses.
SELECT ap.appointment_id, ap.scheduled_at, a.name AS animal_name,
       v.full_name AS veterinarian_name, mr.clinical_notes,
       d.description AS diagnosis
FROM vetcare.medical_record mr
JOIN vetcare.appointment ap ON ap.appointment_id = mr.appointment_id
JOIN vetcare.animal a ON a.animal_id = ap.animal_id
JOIN vetcare.veterinarian v ON v.veterinarian_id = ap.veterinarian_id
LEFT JOIN vetcare.diagnosis d ON d.record_id = mr.record_id
WHERE a.animal_id = 3
ORDER BY ap.scheduled_at, mr.record_id, d.diagnosis_id;

-- Q5. Treatments and prescribed medications for animal 3.
-- LEFT JOIN also retains treatments without medication.
SELECT t.treatment_id, t.description AS treatment, m.name AS medication,
       m.form, m.strength, tm.dose, tm.frequency, tm.duration_days
FROM vetcare.treatment t
JOIN vetcare.medical_record mr ON mr.record_id = t.record_id
JOIN vetcare.appointment ap ON ap.appointment_id = mr.appointment_id
LEFT JOIN vetcare.treatment_medication tm ON tm.treatment_id = t.treatment_id
LEFT JOIN vetcare.medication m ON m.medication_id = tm.medication_id
WHERE ap.animal_id = 3
ORDER BY t.treatment_id, m.medication_id;

-- Q6. Find medications that have never been prescribed (subquery).
SELECT m.medication_id, m.name, m.form, m.strength
FROM vetcare.medication m
WHERE NOT EXISTS (
    SELECT 1
    FROM vetcare.treatment_medication tm
    WHERE tm.medication_id = m.medication_id
)
ORDER BY m.medication_id;

-- MANAGEMENT REPORT (requires access to veterinarian data)

-- Q7. Count appointments by veterinarian and status (aggregation).
SELECT v.veterinarian_id, v.full_name,
       COUNT(ap.appointment_id) AS total_appointments,
       COUNT(*) FILTER (WHERE ap.status = 'COMPLETED') AS completed,
       COUNT(*) FILTER (WHERE ap.status = 'SCHEDULED') AS scheduled,
       COUNT(*) FILTER (WHERE ap.status = 'CANCELLED') AS cancelled
FROM vetcare.veterinarian v
LEFT JOIN vetcare.appointment ap ON ap.veterinarian_id = v.veterinarian_id
GROUP BY v.veterinarian_id, v.full_name
ORDER BY v.veterinarian_id;

-- ACCOUNTANT

-- Q8. Owners with scheduled appointments or unpaid invoices (set operation).
-- UNION returns each owner only once even if both conditions are true.
SELECT o.owner_id, o.full_name
FROM vetcare.owner o
JOIN vetcare.animal a ON a.owner_id = o.owner_id
JOIN vetcare.appointment ap ON ap.animal_id = a.animal_id
WHERE ap.status = 'SCHEDULED'
UNION
SELECT o.owner_id, o.full_name
FROM vetcare.owner o
JOIN vetcare.vw_invoice_balance b ON b.owner_id = o.owner_id
WHERE b.balance > 0
ORDER BY owner_id;

-- Q9. Total invoiced, paid and outstanding amounts per owner (CTE).
WITH owner_totals AS (
    SELECT owner_id, SUM(invoice_total) AS total_invoiced,
           SUM(paid_total) AS total_paid, SUM(balance) AS total_balance
    FROM vetcare.vw_invoice_balance
    GROUP BY owner_id
)
SELECT o.owner_id, o.full_name,
       COALESCE(t.total_invoiced, 0)::NUMERIC(12,2) AS total_invoiced,
       COALESCE(t.total_paid, 0)::NUMERIC(12,2) AS total_paid,
       COALESCE(t.total_balance, 0)::NUMERIC(12,2) AS total_balance
FROM vetcare.owner o
LEFT JOIN owner_totals t ON t.owner_id = o.owner_id
ORDER BY o.owner_id;

-- Q10. List all invoice balances and demonstrate the function.
SELECT * FROM vetcare.vw_invoice_balance ORDER BY invoice_id;
SELECT vetcare.fn_invoice_balance(1) AS fully_paid,
       vetcare.fn_invoice_balance(2) AS partially_paid,
       vetcare.fn_invoice_balance(3) AS unpaid,
       vetcare.fn_invoice_balance(-1) AS nonexistent_invoice;

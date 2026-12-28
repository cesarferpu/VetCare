-- VetCare - Part B: fictional test data
-- Run immediately after 01_create_schema.sql on an empty schema.
-- Identity values start at 1; the references below use that insertion order.
BEGIN;

INSERT INTO vetcare.owner (full_name, phone, email, address) VALUES
('Ana Silva', '900000001', 'ana@example.com', 'Santarem'),
('Bruno Costa', '900000002', 'bruno@example.com', 'Lisbon'),
('Carla Dias', '900000003', 'carla@example.com', 'Porto'),
('Daniel Sousa', '900000004', 'daniel@example.com', 'Santarem'),
('Eva Martins', '900000005', NULL, 'Coimbra'),
('Luis Ferreira', '900000006', NULL, NULL);

INSERT INTO vetcare.animal (owner_id, name, species, breed, birth_date) VALUES
(1, 'Luna', 'Dog', 'Labrador', '2020-04-15'),
(1, 'Milo', 'Cat', 'European Shorthair', '2022-08-20'),
(2, 'Max', 'Dog', 'Mixed', '2019-01-10'),
(3, 'Nina', 'Cat', NULL, '2021-06-02'),
(4, 'Rocky', 'Dog', 'Beagle', '2023-02-11'),
(5, 'Snow', 'Rabbit', NULL, NULL),
(5, 'Kiko', 'Bird', NULL, '2024-03-01');

INSERT INTO vetcare.veterinarian (full_name, license_number, email, phone) VALUES
('Maria Lopes', 'VET001', 'maria@example.com', '900000101'),
('Joao Santos', 'VET002', 'joao@example.com', '900000102'),
('Rita Almeida', 'VET003', 'rita@example.com', NULL);

INSERT INTO vetcare.appointment (animal_id, veterinarian_id, scheduled_at, reason, status) VALUES
(1, 1, '2026-12-01 09:00+00', 'Routine consultation', 'COMPLETED'),
(2, 2, '2026-12-01 09:00+00', 'Follow-up consultation', 'COMPLETED'),
(3, 1, '2026-12-01 09:30+00', 'Skin examination', 'COMPLETED'),
(4, 3, '2026-12-02 10:00+00', 'General examination', 'COMPLETED'),
(5, 2, '2026-12-02 11:00+00', 'Vaccination appointment', 'COMPLETED'),
(1, 1, '2027-01-05 09:00+00', 'Follow-up consultation', 'SCHEDULED'),
(6, 3, '2027-01-05 10:00+00', 'Routine consultation', 'SCHEDULED'),
(2, 1, '2027-01-05 09:00+00', 'Routine consultation', 'CANCELLED'),
(3, 2, '2027-01-06 09:00+00', 'Follow-up consultation', 'SCHEDULED'),
(4, 3, '2027-01-06 10:00+00', 'Routine consultation', 'SCHEDULED');

INSERT INTO vetcare.medical_record (appointment_id, clinical_notes, recorded_at) VALUES
(1, 'Routine examination recorded.', '2026-12-01 09:30+00'),
(2, 'Follow-up findings recorded.', '2026-12-01 09:30+00'),
(3, 'Skin examination recorded.', '2026-12-01 10:00+00'),
(4, 'General examination recorded.', '2026-12-02 10:30+00'),
(5, 'Vaccination visit recorded.', '2026-12-02 11:30+00');

INSERT INTO vetcare.diagnosis (record_id, description) VALUES
(1, 'Routine examination'), (2, 'Follow-up assessment'),
(3, 'Skin irritation'), (3, 'Dry skin'), (4, 'General assessment'),
(5, 'Preventive care');

INSERT INTO vetcare.treatment (record_id, description) VALUES
(1, 'Routine care'), (2, 'Follow-up care'), (3, 'Skin care plan'),
(3, 'Monitoring plan'), (5, 'Preventive care plan');

-- Fictional catalog and prescription labels, not clinical advice.
INSERT INTO vetcare.medication (name, form, strength) VALUES
('Demo Medicine A', 'Tablet', 'Low'),
('Demo Medicine A', 'Tablet', 'High'),
('Demo Medicine B', 'Liquid', 'Standard'),
('Demo Medicine C', 'Gel', 'Standard'),
('Demo Medicine D', 'Tablet', 'Standard');

INSERT INTO vetcare.treatment_medication (treatment_id, medication_id, dose, frequency, duration_days) VALUES
(2, 1, 'Demo dose A', 'Demo schedule A', 3),
(3, 3, 'Demo dose B', 'Demo schedule B', 5),
(3, 4, 'Demo dose C', 'Demo schedule C', 5),
(4, 1, 'Demo dose A', 'Demo schedule A', 2);

INSERT INTO vetcare.invoice (appointment_id, issued_at) VALUES
(1, '2026-12-01 09:35+00'), (2, '2026-12-01 09:35+00'),
(3, '2026-12-01 10:05+00'), (4, '2026-12-02 10:35+00');

INSERT INTO vetcare.invoice_line (invoice_id, line_no, description, quantity, unit_price) VALUES
(1, 1, 'Consultation', 1, 35.00), (1, 2, 'Routine examination', 1, 15.00),
(2, 1, 'Follow-up consultation', 1, 30.00), (2, 2, 'Medication', 2, 10.00),
(3, 1, 'Skin examination', 1, 40.00), (3, 2, 'Medication', 1, 20.00),
(4, 1, 'General examination', 1, 25.00);

-- Invoice 1 fully paid; 2 partially paid; 3 unpaid; 4 fully paid.
INSERT INTO vetcare.payment (invoice_id, amount, paid_at, method) VALUES
(1, 20.00, '2026-12-01 09:40+00', 'CASH'),
(1, 30.00, '2026-12-01 09:45+00', 'CARD'),
(2, 15.00, '2026-12-01 09:40+00', 'CARD'),
(4, 25.00, '2026-12-02 10:40+00', 'TRANSFER');

COMMIT;

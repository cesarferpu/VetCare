# Relational Schema and Normalization

## 1. Relational schema

The following relational schema is implemented in VetCare.

### Owner
- owner_id (PK)
- full_name
- phone
- email
- address

### Animal
- animal_id (PK)
- owner_id (FK -> Owner)
- name
- species
- breed
- birth_date

### Veterinarian
- veterinarian_id (PK)
- full_name
- license_number
- email
- phone

### Appointment
- appointment_id (PK)
- animal_id (FK -> Animal)
- veterinarian_id (FK -> Veterinarian)
- scheduled_at
- reason
- status

### MedicalRecord
- record_id (PK)
- appointment_id (FK -> Appointment, UNIQUE)
- clinical_notes
- recorded_at

### Diagnosis
- diagnosis_id (PK)
- record_id (FK -> MedicalRecord)
- description

### Treatment
- treatment_id (PK)
- record_id (FK -> MedicalRecord)
- description

### Medication
- medication_id (PK)
- name
- form
- strength

### TreatmentMedication
- treatment_id (PK, FK -> Treatment)
- medication_id (PK, FK -> Medication)
- dose
- frequency
- duration_days

### Invoice
- invoice_id (PK)
- appointment_id (FK -> Appointment, UNIQUE)
- issued_at

### InvoiceLine
- invoice_id (PK, FK -> Invoice)
- line_no (PK)
- description
- quantity
- unit_price

### Payment
- payment_id (PK)
- invoice_id (FK -> Invoice)
- amount
- paid_at
- method

## 2. Main integrity constraints

The most relevant integrity constraints are the following:

- `owner_id`, `animal_id`, `veterinarian_id`, `appointment_id`, `record_id`, `diagnosis_id`, `treatment_id`, `medication_id`, `invoice_id`, and `payment_id` are primary keys.
- `license_number` in Veterinarian must be unique.
- The combination `(name, form, strength)` in Medication must be unique.
- Non-cancelled appointments cannot share the same veterinarian or animal in a 30-minute slot.
- Invoices must have at least one line and payments must not exceed the invoice total.
- Medical records and invoices must refer to completed appointments.
- `appointment_id` in MedicalRecord must be unique, because one appointment can generate at most one medical record.
- `appointment_id` in Invoice must be unique, because one appointment can generate at most one invoice.
- `duration_days > 0`
- `quantity > 0`
- `unit_price > 0`
- `amount > 0`
- appointment status must belong to the allowed set.
- payment method must be CASH, CARD or TRANSFER.
- `birth_date` should not be in the future.

The constraints follow directly from the clinic's requirements and are enforced in the database.

## 3. Functional dependencies

The main functional dependencies are the following:

- `owner_id -> full_name, phone, email, address`
- `animal_id -> owner_id, name, species, breed, birth_date`
- `veterinarian_id -> full_name, license_number, email, phone`
- `license_number -> veterinarian_id, full_name, email, phone`
- `appointment_id -> animal_id, veterinarian_id, scheduled_at, reason, status`
- `record_id -> appointment_id, clinical_notes, recorded_at`
- `appointment_id -> record_id, clinical_notes, recorded_at`
- `diagnosis_id -> record_id, description`
- `treatment_id -> record_id, description`
- `medication_id -> name, form, strength`
- `(name, form, strength) -> medication_id`
- `(treatment_id, medication_id) -> dose, frequency, duration_days`
- `invoice_id -> appointment_id, issued_at`
- `appointment_id -> invoice_id, issued_at`
- `(invoice_id, line_no) -> description, quantity, unit_price`
- `payment_id -> invoice_id, amount, paid_at, method`

## 4. Normalization

The schema was designed to satisfy **Third Normal Form (3NF)**.

### First Normal Form (1NF)
All attributes are atomic. There are no repeating groups or multivalued attributes stored in the same column.

### Second Normal Form (2NF)
Tables with composite primary keys, such as `TreatmentMedication` and `InvoiceLine`, do not contain partial dependencies. Non-key attributes depend on the whole composite key.

For example:
- In `TreatmentMedication`, `dose`, `frequency`, and `duration_days` depend on the combination `(treatment_id, medication_id)`.
- In `InvoiceLine`, the line description, quantity and unit price depend on `(invoice_id, line_no)`.

### Third Normal Form (3NF)
There are no problematic transitive dependencies between non-key attributes.

Examples:
- Owner information is stored only in `Owner`, not repeated in `Animal`.
- Veterinarian information is stored only in `Veterinarian`, not repeated in `Appointment`.
- Medication information is stored only in `Medication`, not repeated in `Treatment`.
- Invoice line values are stored separately from invoice header data.

This reduces redundancy and avoids update, insertion and deletion anomalies.

In general, the schema is also close to **BCNF**, since determinants are candidate keys or declared unique attributes in the cases considered relevant.

## 5. Final design decisions

The following decisions define the scope of the implemented version:

- One animal has only one owner in this version.
- One appointment is assigned to one veterinarian.
- One completed appointment can generate one medical record and one invoice.
- Payments can be partial, so one invoice may have multiple payments.
- Medications are managed through a many-to-many relationship with treatments.
- The project keeps the scope moderate and avoids unnecessary complexity.

These choices keep the system manageable while covering the main activities of a veterinary clinic.

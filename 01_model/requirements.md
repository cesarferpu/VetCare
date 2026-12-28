# Part A - Requirements Analysis and Data Modeling

## 1. Project overview

The project is called **VetCare - Veterinary Clinic Management System**.

Its purpose is to support the daily activities of a veterinary clinic through a relational database. The system stores information about pet owners, animals, veterinarians, appointments, medical records, diagnoses, treatments, medications, invoices and payments.

The main objective is to replace manual or fragmented record keeping with a centralized system that improves organization, data consistency and access to information.

The system is intended for use in a veterinary clinic where staff need to manage appointments, medical information and billing operations.

## 2. User profiles

The implemented system has three main user profiles.

### Receptionist
- Registers owners and animals
- Schedules, updates and cancels appointments
- Updates basic contact information
- Consults owner, animal and appointment information

### Veterinarian
- Consults the medical history of animals
- Records consultation notes
- Adds diagnoses
- Prescribes treatments
- Uses medication information

### Accountant
- Consults invoices, payments and outstanding balances
- Registers payments
- Prepares billing summaries and follows up on unpaid invoices

## 3. Main operations of the system

The main operations supported by the system are the following:

- Register and update owners
- Register and update animals
- Schedule appointments
- Change or cancel appointments
- Record medical consultations
- Add diagnoses to a consultation
- Add treatments to a consultation
- Associate medications with treatments
- Generate an invoice for a completed appointment
- Register one or more payments for an invoice
- Consult financial information and prepare billing summaries

## 4. Main business rules

The following business rules were identified for the first version of the system:

1. Each animal belongs to exactly one owner.
2. One owner can have several animals.
3. Each appointment is associated with exactly one animal.
4. Each appointment is assigned to exactly one veterinarian.
5. A veterinarian can attend many appointments.
6. An appointment has a status. The allowed values are `SCHEDULED`, `COMPLETED`, and `CANCELLED`.
7. A completed appointment may generate one medical record.
8. Each medical record belongs to one appointment only.
9. A medical record may contain multiple diagnoses.
10. A medical record may contain multiple treatments.
11. A treatment may use several medications.
12. The same medication may be used in different treatments.
13. An invoice is associated with one appointment.
14. One invoice may contain several invoice lines.
15. One invoice may receive several payments.
16. Payment amount must be greater than zero.
17. Quantity and unit price in invoice lines must be greater than zero.
18. Birth date of an animal cannot be in the future.
19. License number of a veterinarian must be unique.
20. The combination of medication name, form and strength must be unique.
21. Appointments use fixed 30-minute slots. A veterinarian or animal cannot have two non-cancelled appointments in the same slot.
22. An invoice can only be issued for a completed appointment, with at most one invoice per appointment and at least one line per invoice.
23. The sum of payments cannot exceed the invoice total.
24. Completed appointments cannot be reopened or reassigned. Ownership transfers are outside the scope of this version.
25. Payment methods are CASH, CARD and TRANSFER.

These rules are implemented with primary and foreign keys, `CHECK` and `UNIQUE` constraints, indexes and triggers in PostgreSQL.

## 5. Conceptual model

The conceptual model is based on the following entities:

- Owner
- Animal
- Veterinarian
- Appointment
- MedicalRecord
- Diagnosis
- Treatment
- Medication
- Invoice
- Payment

To correctly represent the domain, two additional associative/detail entities are included:

- TreatmentMedication
- InvoiceLine

### Main relationships

- One owner can have many animals, and each animal belongs to one owner.
- One animal can have many appointments, and each appointment belongs to one animal.
- One veterinarian can be assigned to many appointments, and each appointment is assigned to one veterinarian.
- One appointment can generate one medical record.
- One medical record can have many diagnoses.
- One medical record can have many treatments.
- One treatment can use many medications, and one medication can be used in many treatments.
- One appointment can generate one invoice.
- One invoice can contain many invoice lines.
- One invoice can receive many payments.

The model is illustrated in vetcare_er.png.

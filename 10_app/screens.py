"""Static SQL and forms. Each screen uses only its role's granted privileges."""
from datetime import datetime
from decimal import Decimal, InvalidOperation


def required(value):
    value = value.strip()
    if not value:
        raise ValueError("Complete all required fields.")
    return value


def optional(value):
    return value.strip() or None


def positive_id(value):
    try:
        result = int(value)
        if result > 0:
            return result
    except ValueError:
        pass
    raise ValueError("Enter a positive integer ID.")


def amount(value):
    try:
        result = Decimal(value.strip())
        if result.is_finite() and result > 0 and result == result.quantize(Decimal("0.01")):
            return result
    except InvalidOperation:
        pass
    raise ValueError("Enter a positive amount with at most two decimal places (e.g. 10.00).")


def scheduled_time(value):
    try:
        result = datetime.fromisoformat(value.strip())
        if result.tzinfo is not None:
            return result
    except ValueError:
        pass
    raise ValueError("Use YYYY-MM-DD HH:MM+00:00 (UTC), e.g. 2027-01-08 10:00+00:00.")


# Field tuples: (label, converter or allowed choices).
# Action tuples: (button label, SQL, fields, selected-row ID field or None).
OWNERS = {
    "columns": ("Owner ID", "Full name", "Phone", "Email", "Address"),
    "query": "SELECT owner_id, full_name, phone, email, address FROM vetcare.owner ORDER BY owner_id LIMIT 500",
    "search": "SELECT owner_id, full_name, phone, email, address FROM vetcare.owner WHERE full_name ILIKE %s ORDER BY owner_id LIMIT 500",
    "actions": [
        ("Register owner", "INSERT INTO vetcare.owner (full_name, phone, email, address) VALUES (%s, %s, %s, %s) RETURNING owner_id", [("Full name", required), ("Phone", required), ("Email (optional)", optional), ("Address (optional)", optional)], None),
        ("Update phone", "UPDATE vetcare.owner SET phone = %s WHERE owner_id = %s RETURNING owner_id", [("New phone", required), ("Owner ID", positive_id)], 1),
    ],
}
ANIMALS = {
    "columns": ("Animal ID", "Name", "Species", "Breed", "Owner"),
    "query": """SELECT a.animal_id, a.name, a.species, a.breed, o.full_name
                 FROM vetcare.animal a JOIN vetcare.owner o USING (owner_id)
                 ORDER BY a.animal_id LIMIT 500""",
}
VETS = {
    "columns": ("Vet ID", "Full name", "License", "Email"),
    "query": "SELECT veterinarian_id, full_name, license_number, email FROM vetcare.veterinarian ORDER BY veterinarian_id LIMIT 500",
}
APPOINTMENTS = {
    "columns": ("Appointment ID", "Animal", "Vet", "Date / time (UTC)", "Status", "Reason"),
    "query": """SELECT ap.appointment_id, a.name, v.full_name,
                 to_char(ap.scheduled_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI'), ap.status, ap.reason
                 FROM vetcare.appointment ap JOIN vetcare.animal a USING (animal_id)
                 JOIN vetcare.veterinarian v USING (veterinarian_id)
                 ORDER BY ap.scheduled_at, ap.appointment_id LIMIT 500""",
}
RECEPTION_APPOINTMENTS = dict(APPOINTMENTS, actions=[
    ("Schedule appointment", "INSERT INTO vetcare.appointment (animal_id, veterinarian_id, scheduled_at, reason) VALUES (%s, %s, %s, %s) RETURNING appointment_id",
     [("Animal ID", positive_id), ("Vet ID", positive_id), ("Date/time (YYYY-MM-DD HH:MM+00:00)", scheduled_time), ("Reason", required)], None),
])
VET_APPOINTMENTS = dict(APPOINTMENTS, actions=[
    ("Update appointment status", "UPDATE vetcare.appointment SET status = %s WHERE appointment_id = %s RETURNING appointment_id",
     [("Status", ("COMPLETED", "CANCELLED", "SCHEDULED")), ("Appointment ID", positive_id)], 1),
])
RECORDS = {
    "columns": ("Record ID", "Appointment ID", "Animal", "Clinical notes"),
    "query": """SELECT mr.record_id, mr.appointment_id, a.name, mr.clinical_notes
                 FROM vetcare.medical_record mr JOIN vetcare.appointment ap USING (appointment_id)
                 JOIN vetcare.animal a USING (animal_id) ORDER BY mr.record_id LIMIT 500""",
    "actions": [
        ("Update clinical notes", "UPDATE vetcare.medical_record SET clinical_notes = %s WHERE record_id = %s RETURNING record_id", [("Clinical notes", required), ("Record ID", positive_id)], 1),
        ("Add diagnosis", "INSERT INTO vetcare.diagnosis (record_id, description) VALUES (%s, %s) RETURNING diagnosis_id", [("Record ID", positive_id), ("Diagnosis", required)], 0),
    ],
}
DIAGNOSES = {
    "columns": ("Diagnosis ID", "Record ID", "Description"),
    "query": "SELECT diagnosis_id, record_id, description FROM vetcare.diagnosis ORDER BY diagnosis_id LIMIT 500",
}
INVOICES = {
    "columns": ("Invoice ID", "Owner", "Total", "Paid", "Balance"),
    "query": """SELECT b.invoice_id, o.full_name, b.invoice_total, b.paid_total, b.balance
                 FROM vetcare.vw_invoice_balance b JOIN vetcare.owner o USING (owner_id)
                 ORDER BY b.invoice_id LIMIT 500""",
    "actions": [
        ("Register payment", "INSERT INTO vetcare.payment (invoice_id, amount, method) VALUES (%s, %s, %s) RETURNING payment_id",
         [("Invoice ID", positive_id), ("Amount", amount), ("Method", ("CASH", "CARD", "TRANSFER"))], 0),
    ],
}
PAYMENTS = {
    "columns": ("Payment ID", "Invoice ID", "Amount", "Method", "Paid at (UTC)"),
    "query": """SELECT payment_id, invoice_id, amount, method,
                 to_char(paid_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI')
                 FROM vetcare.payment ORDER BY payment_id DESC LIMIT 500""",
}

SCREENS = {
    "Receptionist": {"Owners": OWNERS, "Animals": ANIMALS, "Veterinarians": VETS, "Appointments": RECEPTION_APPOINTMENTS},
    "Veterinarian": {"Medical records": RECORDS, "Diagnoses": DIAGNOSES, "Appointments": VET_APPOINTMENTS},
    "Accountant": {"Invoice balances": INVOICES, "Payments": PAYMENTS},
}

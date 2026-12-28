-- VetCare - Part B: database structure
-- Run in a dedicated database. This resets only the vetcare schema.
BEGIN;
DROP SCHEMA IF EXISTS vetcare CASCADE;
CREATE SCHEMA vetcare;

CREATE TABLE vetcare.owner (
    owner_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name TEXT NOT NULL CHECK (btrim(full_name) <> ''),
    phone TEXT NOT NULL CHECK (btrim(phone) <> ''),
    email TEXT,
    address TEXT
);

CREATE TABLE vetcare.animal (
    animal_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_id INTEGER NOT NULL REFERENCES vetcare.owner(owner_id) ON DELETE RESTRICT,
    name TEXT NOT NULL CHECK (btrim(name) <> ''),
    species TEXT NOT NULL CHECK (btrim(species) <> ''),
    breed TEXT,
    birth_date DATE
);

CREATE TABLE vetcare.veterinarian (
    veterinarian_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name TEXT NOT NULL CHECK (btrim(full_name) <> ''),
    license_number TEXT NOT NULL UNIQUE CHECK (btrim(license_number) <> ''),
    email TEXT,
    phone TEXT
);

CREATE TABLE vetcare.appointment (
    appointment_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    animal_id INTEGER NOT NULL REFERENCES vetcare.animal(animal_id) ON DELETE RESTRICT,
    veterinarian_id INTEGER NOT NULL REFERENCES vetcare.veterinarian(veterinarian_id) ON DELETE RESTRICT,
    scheduled_at TIMESTAMPTZ NOT NULL,
    reason TEXT NOT NULL CHECK (btrim(reason) <> ''),
    status TEXT NOT NULL DEFAULT 'SCHEDULED',
    CONSTRAINT ck_appointment_status CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    -- Every appointment starts on a fixed 30-minute slot.
    CONSTRAINT ck_appointment_slot CHECK (mod(extract(epoch FROM scheduled_at), 1800) = 0)
);

-- Cancelled appointments release their time slot.
CREATE UNIQUE INDEX uq_veterinarian_slot
ON vetcare.appointment (veterinarian_id, scheduled_at)
WHERE status <> 'CANCELLED';

CREATE UNIQUE INDEX uq_animal_slot
ON vetcare.appointment (animal_id, scheduled_at)
WHERE status <> 'CANCELLED';

CREATE TABLE vetcare.medical_record (
    record_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appointment_id INTEGER NOT NULL UNIQUE REFERENCES vetcare.appointment(appointment_id) ON DELETE RESTRICT,
    clinical_notes TEXT NOT NULL CHECK (btrim(clinical_notes) <> ''),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE vetcare.diagnosis (
    diagnosis_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_id INTEGER NOT NULL REFERENCES vetcare.medical_record(record_id) ON DELETE RESTRICT,
    description TEXT NOT NULL CHECK (btrim(description) <> '')
);

CREATE TABLE vetcare.treatment (
    treatment_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_id INTEGER NOT NULL REFERENCES vetcare.medical_record(record_id) ON DELETE RESTRICT,
    description TEXT NOT NULL CHECK (btrim(description) <> '')
);

CREATE TABLE vetcare.medication (
    medication_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL CHECK (btrim(name) <> ''),
    form TEXT NOT NULL CHECK (btrim(form) <> ''),
    strength TEXT NOT NULL CHECK (btrim(strength) <> ''),
    UNIQUE (name, form, strength)
);

CREATE TABLE vetcare.treatment_medication (
    treatment_id INTEGER REFERENCES vetcare.treatment(treatment_id) ON DELETE RESTRICT,
    medication_id INTEGER REFERENCES vetcare.medication(medication_id) ON DELETE RESTRICT,
    dose TEXT NOT NULL CHECK (btrim(dose) <> ''),
    frequency TEXT NOT NULL CHECK (btrim(frequency) <> ''),
    duration_days INTEGER NOT NULL CHECK (duration_days > 0),
    PRIMARY KEY (treatment_id, medication_id)
);

CREATE TABLE vetcare.invoice (
    invoice_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appointment_id INTEGER NOT NULL UNIQUE REFERENCES vetcare.appointment(appointment_id) ON DELETE RESTRICT,
    issued_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE vetcare.invoice_line (
    invoice_id INTEGER REFERENCES vetcare.invoice(invoice_id) ON DELETE RESTRICT,
    line_no INTEGER CHECK (line_no > 0),
    description TEXT NOT NULL CHECK (btrim(description) <> ''),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price > 0 AND unit_price <> 'NaN'::numeric),
    PRIMARY KEY (invoice_id, line_no)
);

CREATE TABLE vetcare.payment (
    payment_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    invoice_id INTEGER NOT NULL REFERENCES vetcare.invoice(invoice_id) ON DELETE RESTRICT,
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0 AND amount <> 'NaN'::numeric),
    paid_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    method TEXT NOT NULL CHECK (method IN ('CASH', 'CARD', 'TRANSFER'))
);

-- A future date is checked when the animal is inserted or updated.
-- Ownership transfers are outside the scope of this version.
CREATE FUNCTION vetcare.check_animal() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.birth_date > CURRENT_DATE THEN
        RAISE EXCEPTION 'Birth date cannot be in the future' USING ERRCODE = '23514';
    END IF;
    IF TG_OP = 'UPDATE' THEN
        IF NEW.owner_id <> OLD.owner_id THEN
            RAISE EXCEPTION 'Ownership transfers are not supported' USING ERRCODE = '23514';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_check_animal
BEFORE INSERT OR UPDATE ON vetcare.animal
FOR EACH ROW EXECUTE FUNCTION vetcare.check_animal();

-- Completed appointments cannot be reopened or reassigned.
CREATE FUNCTION vetcare.protect_completed_appointment() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.status = 'COMPLETED' AND
       (NEW.status <> OLD.status OR NEW.animal_id <> OLD.animal_id OR
        NEW.veterinarian_id <> OLD.veterinarian_id OR NEW.scheduled_at <> OLD.scheduled_at) THEN
        RAISE EXCEPTION 'A completed appointment cannot be reopened or reassigned' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_protect_completed_appointment
BEFORE UPDATE ON vetcare.appointment
FOR EACH ROW EXECUTE FUNCTION vetcare.protect_completed_appointment();

-- Only completed appointments can have a medical record or an invoice.
CREATE FUNCTION vetcare.check_completed_appointment() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    appointment_status TEXT;
BEGIN
    SELECT status INTO appointment_status
    FROM vetcare.appointment
    WHERE appointment_id = NEW.appointment_id
    FOR SHARE;

    IF appointment_status IS DISTINCT FROM 'COMPLETED' THEN
        RAISE EXCEPTION 'The appointment must be completed' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_record_completed
BEFORE INSERT OR UPDATE OF appointment_id ON vetcare.medical_record
FOR EACH ROW EXECUTE FUNCTION vetcare.check_completed_appointment();

CREATE TRIGGER trg_invoice_completed
BEFORE INSERT OR UPDATE OF appointment_id ON vetcare.invoice
FOR EACH ROW EXECUTE FUNCTION vetcare.check_completed_appointment();

-- Payments must never exceed the invoice total.
-- The same check is used when a payment or an invoice line changes.
CREATE FUNCTION vetcare.check_invoice_balance() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    target_invoice INTEGER;
    invoice_total NUMERIC;
    paid_total NUMERIC;
BEGIN
    IF TG_OP = 'DELETE' THEN
        target_invoice := OLD.invoice_id;
    ELSE
        target_invoice := NEW.invoice_id;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NEW.invoice_id <> OLD.invoice_id THEN
            RAISE EXCEPTION 'Moving a line or payment to another invoice is not supported' USING ERRCODE = '23514';
        END IF;
    END IF;

    -- Serialize changes to the same invoice. No business value changes.
    -- A real row update also detects conflicting snapshot-isolated writes.
    UPDATE vetcare.invoice SET issued_at = issued_at
    WHERE invoice_id = target_invoice;

    SELECT COALESCE(SUM(quantity * unit_price), 0) INTO invoice_total
    FROM vetcare.invoice_line WHERE invoice_id = target_invoice;

    SELECT COALESCE(SUM(amount), 0) INTO paid_total
    FROM vetcare.payment WHERE invoice_id = target_invoice;

    IF paid_total > invoice_total THEN
        RAISE EXCEPTION 'Payments exceed the invoice total' USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_payment_balance
AFTER INSERT OR UPDATE OR DELETE ON vetcare.payment
FOR EACH ROW EXECUTE FUNCTION vetcare.check_invoice_balance();

CREATE TRIGGER trg_line_balance
AFTER INSERT OR UPDATE OR DELETE ON vetcare.invoice_line
FOR EACH ROW EXECUTE FUNCTION vetcare.check_invoice_balance();

-- An invoice must have at least one line when its transaction is committed.
-- This is deferred so the invoice header can be inserted before its lines.
CREATE FUNCTION vetcare.check_invoice_has_lines() RETURNS TRIGGER
LANGUAGE plpgsql AS $$
DECLARE
    target_invoice INTEGER;
BEGIN
    IF TG_OP = 'DELETE' THEN
        target_invoice := OLD.invoice_id;
    ELSE
        target_invoice := NEW.invoice_id;
    END IF;
    IF EXISTS (SELECT 1 FROM vetcare.invoice WHERE invoice_id = target_invoice)
       AND NOT EXISTS (SELECT 1 FROM vetcare.invoice_line WHERE invoice_id = target_invoice) THEN
        RAISE EXCEPTION 'An invoice must have at least one line' USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_invoice_has_lines
AFTER INSERT ON vetcare.invoice
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION vetcare.check_invoice_has_lines();

CREATE CONSTRAINT TRIGGER trg_last_invoice_line
AFTER DELETE ON vetcare.invoice_line
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION vetcare.check_invoice_has_lines();

COMMIT;

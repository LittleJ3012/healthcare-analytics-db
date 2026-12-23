--Implementing business rules to ensure data integrity. 

-- ============================================================
-- SECTION 01
-- ============================================================

--BR01: Adding a validation step for blood type of patients 
ALTER TABLE clinical.patient
ADD CONSTRAINT chk_patient_blood_type
CHECK (blood_type IN ('O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'));

--BR02: Operational status for hospital beds
ALTER TABLE hospital.bed
ADD CONSTRAINT chk_bed_operational_status
CHECK(operational_status IN ('available', 'maintenance', 'deactivated'));

--BR03: Defining encounter types
ALTER TABLE clinical.encounter
ADD CONSTRAINT chk_encounter_type
CHECK (encounter_type IN ('outpatient','emergency','inpatient'));

--BR04:Checking the levels of priority of encounters 
ALTER TABLE clinical.encounter
ADD CONSTRAINT chk_encounter_priority_level CHECK(priority_level BETWEEN 1 AND 5);

--BR05: Checking appointment date 
ALTER TABLE clinical.appointment
ADD CONSTRAINT chk_appointment_scheduled_date CHECK(scheduled_at >= created_at);

--BR06: Checking cancellation_reason values
ALTER TABLE clinical.appointment
ADD CONSTRAINT chk_appointment_cancellation_reason
CHECK(status <> 'cancelled' OR (cancellation_reason IS NULL AND TRIM(cancellation_reason) <> ''));

--BR07: Rejecting the registration of patients which birth dates are in next years 
ALTER TABLE clinical.patient 
ADD CONSTRAINT chk_patient_birth_date CHECK(birth_date <= CURRENT_DATE);

--BR08: Establishing valid values of status for Encounters
ALTER TABLE clinical.Encounter
ADD CONSTRAINT chk_encounter_status 
CHECK (status IN ('registered', 'in_progress', 'on_hold', 'completed', 'cancelled', 'discontinued'));

-- ============================================================
-- SECTION 02: ADVANCED REFERENTIAL INTEGRITY
-- ============================================================

-- BR09: Validate the doctor's specialty for appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT doc_appointment
FOREIGN KEY(doctor_id, specialty_id) REFERENCES hospital.Doctor_specialties(doctor_id, specialty_id);

-- BR10: Validate the doctor's department for appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT doc_app_dep
FOREIGN KEY(doctor_id, department_id) REFERENCES hospital.Doctor_departments(doctor_id, department_id);

-- BR11: Ensure patient consistency between encounters and appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT uq_appointment_patient
UNIQUE(appointment_id, patient_id);

ALTER TABLE clinical.Encounter
ADD CONSTRAINT appointment_patient
FOREIGN KEY(appointment_id, patient_id) REFERENCES clinical.appointment(appointment_id, patient_id);

-- BR12: Ensure patient consistency between encounters and admissions
ALTER TABLE hospital.Admission
ADD CONSTRAINT uq_admission_patient
UNIQUE(admission_id, patient_id);

ALTER TABLE clinical.Encounter
ADD CONSTRAINT admission_patient
FOREIGN KEY(admission_id, patient_id) REFERENCES hospital.Admission(admission_id, patient_id);

-- BR13: Validate the doctor's specialty for encounters
ALTER TABLE clinical.Encounter
ADD CONSTRAINT doc_encounter_sp
FOREIGN KEY(doctor_id, specialty_id) REFERENCES hospital.Doctor_specialties(doctor_id, specialty_id);

-- BR14: Validate the doctor's department for encounters
ALTER TABLE clinical.Encounter
ADD CONSTRAINT doc_encounter_dep
FOREIGN KEY(doctor_id, department_id) REFERENCES hospital.Doctor_departments(doctor_id, department_id); 



-- ============================================================
-- SECTION 03: CONDITIONAL UNIQUENESS
-- ============================================================

--BR15
CREATE UNIQUE INDEX doc_specialty 
ON hospital.doctor_specialties(doctor_id, specialty_id) 
WHERE is_primary = TRUE;

--BR16
CREATE UNIQUE INDEX main_diagnosis 
ON clinical.Encounter_diagnoses(encounter_id, diagnosis_id)
WHERE diagnosis_type = 'primary';


-- ============================================================
-- SECTION 04: TEMPORAL INTEGRITY 
-- ============================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;

--BR17: Prevention of overlapping bed occupancy
ALTER TABLE hospital.bed_occupancy
ADD CONSTRAINT occupancy_overlaps
EXCLUDE USING gist(
    bed_id WITH =,
    TSTZRANGE(occupied_from, occupied_until, '[)') WITH &&
);

--BR18: Prevention of simultaneous beds per admission
ALTER TABLE hospital.bed_occupancy
ADD CONSTRAINT admission_overlaps
EXCLUDE USING gist(
    admission_id WITH =,
    TSTZRANGE(occupied_from, occupied_until, '[)') WITH &&
);

-- ============================================================
-- SECTION 05: COMPLEX BUSINESS RULES
-- ============================================================

--BR20: Appointment eligibility validation

CREATE OR REPLACE FUNCTION clinical.validate_appointments() RETURNS TRIGGER AS $$
DECLARE appointment_status VARCHAR(20);
BEGIN
    SELECT status
    INTO appointment_status
    FROM clinical.Appointment
    WHERE appointment_id = NEW.appointment_id;
    
    IF appointment_status IN ('cancelled', 'no_show') THEN
        RAISE EXCEPTION 'The appointment cannot be associated with an encounter';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION clinical.validate_status() RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status IN ('cancelled', 'no_show') 
    AND EXISTS (
        SELECT 1
        FROM clinical.Encounter
        WHERE appointment_id = NEW.appointment_id
    )
    THEN
        RAISE EXCEPTION 'An appointment already associated with an encounter cannot be cancelled or marked as no_show';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_appointment
BEFORE INSERT OR UPDATE 
ON clinical.Encounter
FOR EACH ROW  
EXECUTE FUNCTION clinical.validate_appointments();

CREATE TRIGGER trg_validate_status
BEFORE UPDATE OF status
ON clinical.Appointment
FOR EACH ROW  
EXECUTE FUNCTION clinical.validate_status();


--BR21: Prevention of occupancy of unavailable beds

--A bed_occupancy record cannot be registered if bed is under maintence or deactivated
CREATE OR REPLACE FUNCTION hospital.unavailable_occupying() RETURNS TRIGGER AS $$
DECLARE bed_status VARCHAR(20);
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.bed_id = OLD.bed_id THEN
            RETURN NEW;
        END IF;
    END IF;

    SELECT operational_status
    INTO bed_status
    FROM hospital.Bed
    WHERE bed_id = NEW.bed_id;

    IF bed_status NOT IN('available') THEN
        RAISE EXCEPTION 'A bed that is not available cannot be occupied.';
    END IF;

    RETURN NEW;
END;
$$LANGUAGE plpgsql;

CREATE TRIGGER trg_bed_occupancy
BEFORE INSERT OR UPDATE OF bed_id
ON hospital.Bed_Occupancy
FOR EACH ROW 
EXECUTE FUNCTION hospital.unavailable_occupying();

-- The operational status of a currently occupied bed
-- cannot be changed to maintenance or deactivated.

CREATE OR REPLACE FUNCTION hospital.occupied_bed()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.operational_status IN ('maintenance', 'deactivated')
    AND NEW.operational_status IS DISTINCT FROM OLD.operational_status
    AND EXISTS (
        SELECT 1
        FROM hospital.Bed_Occupancy
        WHERE bed_id = NEW.bed_id
        AND TSTZRANGE(
            occupied_from,
            occupied_until,
            '[)'
        ) @> NOW()
    )
    THEN
        RAISE EXCEPTION
            'An occupied bed cannot have its operational status changed to maintenance or deactivated.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trig_validate_status_bed
BEFORE UPDATE OF operational_status
ON hospital.Bed
FOR EACH ROW
EXECUTE FUNCTION hospital.occupied_bed();

--BR22: Consistency between occupancy and admission periods


--BR23: Mandatory medical specialty


--BR24: Mandatory medical department


--BR25: Mandatory prescription items

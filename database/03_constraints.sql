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



-- ============================================================
-- SECTION 02: ADVANCED REFERENTIAL INTEGRITY
-- ============================================================

-- BR08: Validate the doctor's specialty for appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT doc_appointment
FOREIGN KEY(doctor_id, specialty_id) REFERENCES hospital.Doctor_specialties(doctor_id, specialty_id);

-- BR09: Validate the doctor's department for appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT doc_app_dep
FOREIGN KEY(doctor_id, department_id) REFERENCES hospital.Doctor_departments(doctor_id, department_id);

-- BR10: Ensure patient consistency between encounters and appointments
ALTER TABLE clinical.appointment
ADD CONSTRAINT uq_appointment_patient
UNIQUE(appointment_id, patient_id);

ALTER TABLE clinical.Encounter
ADD CONSTRAINT appointment_patient
FOREIGN KEY(appointment_id, patient_id) REFERENCES clinical.appointment(appointment_id, patient_id);

-- BR11: Ensure patient consistency between encounters and admissions
ALTER TABLE hospital.Admission
ADD CONSTRAINT uq_admission_patient
UNIQUE(admission_id, patient_id);

ALTER TABLE clinical.Encounter
ADD CONSTRAINT admission_patient
FOREIGN KEY(admission_id, patient_id) REFERENCES hospital.Admission(admission_id, patient_id);

-- BR12: Validate the doctor's specialty for encounters
ALTER TABLE clinical.Encounter
ADD CONSTRAINT doc_encounter_sp
FOREIGN KEY(doctor_id, specialty_id) REFERENCES hospital.Doctor_specialties(doctor_id, specialty_id);

-- BR13: Validate the doctor's department for encounters
ALTER TABLE clinical.Encounter
ADD CONSTRAINT doc_encounter_dep
FOREIGN KEY(doctor_id, department_id) REFERENCES hospital.Doctor_departments(doctor_id, department_id); 



-- ============================================================
-- SECTION 03: CONDITIONAL UNIQUENESS
-- ============================================================

--BR14
CREATE UNIQUE INDEX doc_specialty 
ON hospital.doctor_specialties(doctor_id, specialty_id) 
WHERE is_primary = TRUE;

--BR15
CREATE UNIQUE INDEX main_diagnosis 
ON clinical.Encounter_diagnoses(encounter_id, diagnosis_id)
WHERE diagnosis_type = 'primary';



-- ============================================================
-- SECTION 04: TEMPORAL INTEGRITY 
-- ============================================================

CREATE EXTENSION IF NOT EXISTS btree_gist;

--BR16: Prevention of overlapping bed occupancy
ALTER TABLE hospital.bed_occupancy
ADD CONSTRAINT occupancy_overlaps
EXCLUDE USING gist(
    bed_id WITH =,
    TSTZRANGE(occupied_from, occupied_until, '[)') WITH &&
);

--BR17: Prevention of simultaneous beds per admission
ALTER TABLE hospital.bed_occupancy
ADD CONSTRAINT admission_overlaps
EXCLUDE USING gist(
    admission_id WITH =,
    TSTZRANGE(occupied_from, occupied_until, '[)') WITH &&
);


-- ============================================================
-- SECTION 05: COMPLEX BUSINESS RULES
-- ============================================================
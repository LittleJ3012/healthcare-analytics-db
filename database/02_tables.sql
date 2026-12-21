
-- PROJECT: HEALTHCARE ANALYTICS DATABASE
-- FILE: 02_tables.sql
-- DATABASE MANAGEMENT SYSTEM: PostgreSQL

-- Description:
-- Creation of the relational database tables, including
-- primary keys, foreign keys and basic integrity constraints.

-- Schemas:
--   hospital: Hospital infrastructure and medical staff.
--   clinical: Patient information and clinical records.
-- Total tables: 18
-- Hospital tables: 8
-- Clinical tables: 10
-- Prerequisite: Execute 01_schema.sql before this script.


-- 01. DOCTOR
-- ============================================================

CREATE TABLE hospital.Doctor (
    doctor_id BIGINT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    license_number VARCHAR(20) NOT NULL,
    license_region VARCHAR(10) NOT NULL,
    hire_date DATE NOT NULL,
    employment_type VARCHAR(30),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    UNIQUE (license_number, license_region)
);


-- ============================================================
-- 02. PATIENT
-- ============================================================

CREATE TABLE clinical.Patient (
    patient_id BIGINT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    birth_date DATE NOT NULL,
    sex VARCHAR(20),
    blood_type VARCHAR(3),
    city VARCHAR(100),
    state VARCHAR(50),
    registered_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- ============================================================
-- 03. SPECIALTY
-- ============================================================

CREATE TABLE hospital.Specialty (
    specialty_id INTEGER PRIMARY KEY,
    specialty_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);


-- ============================================================
-- 04. DEPARTMENT
-- ============================================================

CREATE TABLE hospital.Department (
    department_id INTEGER PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    department_type VARCHAR(50) NOT NULL,
    floor_number INTEGER,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);


-- ============================================================
-- 05. BED
-- ============================================================

CREATE TABLE hospital.Bed (
    bed_id BIGINT PRIMARY KEY,
    department_id INTEGER NOT NULL,
    bed_number VARCHAR(20) NOT NULL,
    room_number VARCHAR(20) NOT NULL,
    bed_type VARCHAR(30) NOT NULL,
    operational_status VARCHAR(20) NOT NULL,
    activated_at DATE,

    UNIQUE (department_id, room_number, bed_number),

    FOREIGN KEY (department_id)
        REFERENCES hospital.Department(department_id)
);


-- ============================================================
-- 06. DIAGNOSIS
-- ============================================================

CREATE TABLE clinical.Diagnosis (
    diagnosis_id INTEGER PRIMARY KEY,
    icd_code VARCHAR(15) NOT NULL,
    diagnosis_name VARCHAR(200) NOT NULL,
    description TEXT,
    icd_version VARCHAR(10) NOT NULL,

    UNIQUE (icd_code, icd_version)
);


-- ============================================================
-- 07. PROCEDURE
-- ============================================================

CREATE TABLE clinical.Procedure (
    procedure_id INTEGER PRIMARY KEY,
    procedure_code VARCHAR(30) NOT NULL UNIQUE,
    procedure_name VARCHAR(150) NOT NULL,
    procedure_type VARCHAR(50),
    estimated_duration INTEGER,
    standard_cost NUMERIC(12, 2),
    description TEXT,

    CHECK (estimated_duration > 0),
    CHECK (standard_cost >= 0)
);


-- ============================================================
-- 08. MEDICATION
-- ============================================================

CREATE TABLE clinical.Medication (
    medication_id BIGINT PRIMARY KEY,
    medication_name VARCHAR(150) NOT NULL,
    active_ingredient VARCHAR(150) NOT NULL,
    dosage_form VARCHAR(50),
    strength VARCHAR(50),
    standard_unit_cost NUMERIC(12, 2),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    CHECK (standard_unit_cost >= 0)
);


-- ============================================================
-- 09. DOCTOR_SPECIALTIES
-- Associative table: Doctor and Specialty (N:N)
-- ============================================================

CREATE TABLE hospital.Doctor_specialties (
    doctor_id BIGINT NOT NULL,
    specialty_id INTEGER NOT NULL,
    certified_at DATE,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (doctor_id, specialty_id),

    FOREIGN KEY (doctor_id)
        REFERENCES hospital.Doctor(doctor_id),

    FOREIGN KEY (specialty_id)
        REFERENCES hospital.Specialty(specialty_id)
);


-- ============================================================
-- 10. DOCTOR_DEPARTMENTS
-- Associative table: Doctor and Department (N:N)
-- ============================================================

CREATE TABLE hospital.Doctor_departments (
    doctor_id BIGINT NOT NULL,
    department_id INTEGER NOT NULL,
    assigned_at DATE NOT NULL,
    weekly_workload_hours NUMERIC(5, 2),

    PRIMARY KEY (doctor_id, department_id),

    FOREIGN KEY (doctor_id)
        REFERENCES hospital.Doctor(doctor_id),

    FOREIGN KEY (department_id)
        REFERENCES hospital.Department(department_id),

    CHECK (weekly_workload_hours BETWEEN 0 AND 168)
);


-- ============================================================
-- 11. ADMISSION
-- ============================================================

CREATE TABLE hospital.Admission (
    admission_id BIGINT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    admitted_at TIMESTAMPTZ NOT NULL,
    discharged_at TIMESTAMPTZ,
    admission_type VARCHAR(30) NOT NULL,
    discharge_type VARCHAR(30),
    status VARCHAR(20) NOT NULL,
    admission_reason TEXT,

    FOREIGN KEY (patient_id)
        REFERENCES clinical.Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES hospital.Doctor(doctor_id),

    CHECK (discharged_at >= admitted_at)
);


-- ============================================================
-- 12. BED_OCCUPANCY
-- ============================================================

CREATE TABLE hospital.Bed_Occupancy (
    occupancy_id BIGINT PRIMARY KEY,
    admission_id BIGINT NOT NULL,
    bed_id BIGINT NOT NULL,
    occupied_from TIMESTAMPTZ NOT NULL,
    occupied_until TIMESTAMPTZ,
    transfer_reason TEXT,

    FOREIGN KEY (admission_id)
        REFERENCES hospital.Admission(admission_id),

    FOREIGN KEY (bed_id)
        REFERENCES hospital.Bed(bed_id),

    CHECK (occupied_until > occupied_from)
);


-- ============================================================
-- 13. APPOINTMENT
-- ============================================================

CREATE TABLE clinical.Appointment (
    appointment_id BIGINT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    specialty_id INTEGER NOT NULL,
    department_id INTEGER NOT NULL,
    scheduled_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status VARCHAR(20) NOT NULL,
    appointment_type VARCHAR(30) NOT NULL,
    cancellation_reason TEXT,

    CHECK (status IN (
        'scheduled',
        'confirmed',
        'completed',
        'cancelled',
        'no_show'
    )),

    FOREIGN KEY (patient_id)
        REFERENCES clinical.Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES hospital.Doctor(doctor_id),

    FOREIGN KEY (specialty_id)
        REFERENCES hospital.Specialty(specialty_id),

    FOREIGN KEY (department_id)
        REFERENCES hospital.Department(department_id)
);


-- ============================================================
-- 14. ENCOUNTER
-- ============================================================

CREATE TABLE clinical.Encounter (
    encounter_id BIGINT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    department_id INTEGER NOT NULL,
    specialty_id INTEGER NOT NULL,
    appointment_id BIGINT UNIQUE,
    admission_id BIGINT,
    encounter_type VARCHAR(30) NOT NULL,
    arrival_at TIMESTAMPTZ NOT NULL,
    started_at TIMESTAMPTZ,
    ended_at TIMESTAMPTZ,
    priority_level SMALLINT,
    status VARCHAR(20) NOT NULL,
    clinical_notes TEXT,

    FOREIGN KEY (patient_id)
        REFERENCES clinical.Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES hospital.Doctor(doctor_id),

    FOREIGN KEY (department_id)
        REFERENCES hospital.Department(department_id),

    FOREIGN KEY (specialty_id)
        REFERENCES hospital.Specialty(specialty_id),

    FOREIGN KEY (appointment_id)
        REFERENCES clinical.Appointment(appointment_id),

    FOREIGN KEY (admission_id)
        REFERENCES hospital.Admission(admission_id),

    CHECK (started_at >= arrival_at),
    CHECK (ended_at >= started_at),
    CHECK (ended_at IS NULL OR started_at IS NOT NULL)
);


-- ============================================================
-- 15. ENCOUNTER_DIAGNOSES
-- Associative table: Encounter and Diagnosis (N:N)
-- ============================================================

CREATE TABLE clinical.Encounter_diagnoses (
    encounter_id BIGINT NOT NULL,
    diagnosis_id INTEGER NOT NULL,
    diagnosed_at TIMESTAMPTZ NOT NULL,
    diagnosis_type VARCHAR(20) NOT NULL,
    confirmation_status VARCHAR(30) NOT NULL,

    PRIMARY KEY (encounter_id, diagnosis_id),

    FOREIGN KEY (encounter_id)
        REFERENCES clinical.Encounter(encounter_id),

    FOREIGN KEY (diagnosis_id)
        REFERENCES clinical.Diagnosis(diagnosis_id)
);


-- ============================================================
-- 16. ENCOUNTER_PROCEDURES
-- Associative table: Encounter and Procedure (N:N)
-- ============================================================

CREATE TABLE clinical.Encounter_procedures (
    encounter_procedure_id BIGINT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    procedure_id INTEGER NOT NULL,
    performed_at TIMESTAMPTZ,
    actual_duration INTEGER,
    actual_cost NUMERIC(12, 2),
    status VARCHAR(20) NOT NULL,

    FOREIGN KEY (encounter_id)
        REFERENCES clinical.Encounter(encounter_id),

    FOREIGN KEY (procedure_id)
        REFERENCES clinical.Procedure(procedure_id),

    CHECK (actual_duration > 0),
    CHECK (actual_cost >= 0)
);


-- ============================================================
-- 17. PRESCRIPTION
-- ============================================================

CREATE TABLE clinical.Prescription (
    prescription_id BIGINT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    prescribed_at TIMESTAMPTZ NOT NULL,
    status VARCHAR(20) NOT NULL,
    general_instructions TEXT,

    FOREIGN KEY (encounter_id)
        REFERENCES clinical.Encounter(encounter_id)
);



-- 18. PRESCRIPTION_ITEMS: Associative table: Prescription and Medication (N:N)


CREATE TABLE clinical.Prescription_items (
    prescription_item_id BIGINT PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    medication_id BIGINT NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    frequency VARCHAR(100) NOT NULL,
    route VARCHAR(50),
    duration_days INTEGER,
    quantity NUMERIC(12, 2),

    FOREIGN KEY (prescription_id)
        REFERENCES clinical.Prescription(prescription_id),

    FOREIGN KEY (medication_id)
        REFERENCES clinical.Medication(medication_id),

    CHECK (duration_days > 0),
    CHECK (quantity > 0)
);


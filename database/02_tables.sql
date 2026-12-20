
-- 01. SPECIALTY

CREATE TABLE Specialty (
    specialty_id INTEGER PRIMARY KEY,
    specialty_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);


-- 02. DEPARTMENT

CREATE TABLE Department (
    department_id INTEGER PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    department_type VARCHAR(50) NOT NULL,
    floor_number INTEGER,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);


-- 03. BED

CREATE TABLE Bed (
    bed_id BIGINT PRIMARY KEY,
    department_id INTEGER NOT NULL,
    bed_number VARCHAR(20) NOT NULL,
    room_number VARCHAR(20) NOT NULL,
    bed_type VARCHAR(30) NOT NULL,
    operational_status VARCHAR(20) NOT NULL,
    activated_at DATE,

    UNIQUE (department_id, room_number, bed_number),

    FOREIGN KEY (department_id)
        REFERENCES Department(department_id)
);


-- 04. DIAGNOSIS

CREATE TABLE Diagnosis (
    diagnosis_id INTEGER PRIMARY KEY,
    icd_code VARCHAR(15) NOT NULL,
    diagnosis_name VARCHAR(200) NOT NULL,
    description TEXT,
    icd_version VARCHAR(10) NOT NULL,

    UNIQUE (icd_code, icd_version)
);


-- 05. PROCEDURE

CREATE TABLE Procedure (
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


-- 06. MEDICATION

CREATE TABLE Medication (
    medication_id BIGINT PRIMARY KEY,
    medication_name VARCHAR(150) NOT NULL,
    active_ingredient VARCHAR(150) NOT NULL,
    dosage_form VARCHAR(50),
    strength VARCHAR(50),
    standard_unit_cost NUMERIC(12, 2),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    CHECK (standard_unit_cost >= 0)
);


-- 07. DOCTOR_SPECIALTIES

CREATE TABLE Doctor_specialties (
    doctor_id BIGINT NOT NULL,
    specialty_id INTEGER NOT NULL,
    certified_at DATE,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (doctor_id, specialty_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),

    FOREIGN KEY (specialty_id)
        REFERENCES Specialty(specialty_id)
);


-- 08. DOCTOR_DEPARTMENTS

CREATE TABLE Doctor_departments (
    doctor_id BIGINT NOT NULL,
    department_id INTEGER NOT NULL,
    assigned_at DATE NOT NULL,
    weekly_workload_hours NUMERIC(5, 2),

    PRIMARY KEY (doctor_id, department_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),

    FOREIGN KEY (department_id)
        REFERENCES Department(department_id),

    CHECK (weekly_workload_hours BETWEEN 0 AND 168)
);


-- 09. ADMISSION

CREATE TABLE Admission (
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
        REFERENCES Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),

    CHECK (discharged_at >= admitted_at)
);


-- 10. BED_OCCUPANCY

CREATE TABLE Bed_Occupancy (
    occupancy_id BIGINT PRIMARY KEY,
    admission_id BIGINT NOT NULL,
    bed_id BIGINT NOT NULL,
    occupied_from TIMESTAMPTZ NOT NULL,
    occupied_until TIMESTAMPTZ,
    transfer_reason TEXT,

    FOREIGN KEY (admission_id)
        REFERENCES Admission(admission_id),

    FOREIGN KEY (bed_id)
        REFERENCES Bed(bed_id),

    CHECK (occupied_until > occupied_from)
);


-- 11. APPOINTMENT

CREATE TABLE Appointment (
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
        REFERENCES Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),

    FOREIGN KEY (specialty_id)
        REFERENCES Specialty(specialty_id),

    FOREIGN KEY (department_id)
        REFERENCES Department(department_id)
);


-- 12. ENCOUNTER

CREATE TABLE Encounter (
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
        REFERENCES Patient(patient_id),

    FOREIGN KEY (doctor_id)
        REFERENCES Doctor(doctor_id),

    FOREIGN KEY (department_id)
        REFERENCES Department(department_id),

    FOREIGN KEY (specialty_id)
        REFERENCES Specialty(specialty_id),

    FOREIGN KEY (appointment_id)
        REFERENCES Appointment(appointment_id),

    FOREIGN KEY (admission_id)
        REFERENCES Admission(admission_id),

    CHECK (started_at >= arrival_at),
    CHECK (ended_at >= started_at),
    CHECK (ended_at IS NULL OR started_at IS NOT NULL)
);


-- 13. ENCOUNTER_DIAGNOSES

CREATE TABLE Encounter_diagnoses (
    encounter_id BIGINT NOT NULL,
    diagnosis_id INTEGER NOT NULL,
    diagnosed_at TIMESTAMPTZ NOT NULL,
    diagnosis_type VARCHAR(20) NOT NULL,
    confirmation_status VARCHAR(30) NOT NULL,

    PRIMARY KEY (encounter_id, diagnosis_id),

    FOREIGN KEY (encounter_id)
        REFERENCES Encounter(encounter_id),

    FOREIGN KEY (diagnosis_id)
        REFERENCES Diagnosis(diagnosis_id)
);


-- 14. ENCOUNTER_PROCEDURES

CREATE TABLE Encounter_procedures (
    encounter_procedure_id BIGINT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    procedure_id INTEGER NOT NULL,
    performed_at TIMESTAMPTZ,
    actual_duration INTEGER,
    actual_cost NUMERIC(12, 2),
    status VARCHAR(20) NOT NULL,

    FOREIGN KEY (encounter_id)
        REFERENCES Encounter(encounter_id),

    FOREIGN KEY (procedure_id)
        REFERENCES Procedure(procedure_id),

    CHECK (actual_duration > 0),
    CHECK (actual_cost >= 0)
);


-- 15. PRESCRIPTION

CREATE TABLE Prescription (
    prescription_id BIGINT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    prescribed_at TIMESTAMPTZ NOT NULL,
    status VARCHAR(20) NOT NULL,
    general_instructions TEXT,

    FOREIGN KEY (encounter_id)
        REFERENCES Encounter(encounter_id)
);


-- 16. PRESCRIPTION_ITEMS

CREATE TABLE Prescription_items (
    prescription_item_id BIGINT PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    medication_id BIGINT NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    frequency VARCHAR(100) NOT NULL,
    route VARCHAR(50),
    duration_days INTEGER,
    quantity NUMERIC(12, 2),

    FOREIGN KEY (prescription_id)
        REFERENCES Prescription(prescription_id),

    FOREIGN KEY (medication_id)
        REFERENCES Medication(medication_id),

    CHECK (duration_days > 0),
    CHECK (quantity > 0)
);

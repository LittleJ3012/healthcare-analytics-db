--First constraint: Adding a validation step for blood type of patients 
ALTER TABLE clinical.patient
ADD CONSTRAINT chk_patient_blood_type
CHECK (blood_type IN ('O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'));

--Second constraint: Operational status for hospital beds
ALTER TABLE hospital.bed
ADD CONSTRAINT chk_bed_operational_status
CHECK(operational_status IN ('available', 'maintenance', 'deactivated'));

--Third constraint: Defining encounter types
ALTER TABLE clinical.encounter
ADD CONSTRAINT chk_encounter_type
CHECK (encounter_type IN ('outpatient','emergency','inpatient'));

--Fourth constraint:Checking the levels of priority of encounters 
ALTER TABLE clinical.encounter
ADD CONSTRAINT chk_encounter_priority_level CHECK(priority_level BETWEEN 1 AND 5);

--Fifth constraint: Checking appointment date 
ALTER TABLE clinical.appointment
ADD CONSTRAINT chk_appointment_scheduled_date CHECK(scheduled_at >= created_at);

--Sixth constraint: Checking cancellation_reason values
ALTER TABLE clinical.appointment
ADD CONSTRAINT chk_appointment_cancellation_reason
CHECK(status <> 'cancelled' OR (cancellation_reason IS NULL AND TRIM(cancellation_reason) <> ''));

--Seventh constraint: Rejecting the registration of patients which birth dates are in next years 
ALTER TABLE clinical.patient 
ADD CONSTRAINT chk_patient_birth_date CHECK(birth_date <= CURRENT_DATE);

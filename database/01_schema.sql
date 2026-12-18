-- ==================================================
-- Project: Healthcare Analytics Database
-- Author: Julia Barcellos Paiva
-- Description: Database schema initialization
-- DBMS: PostgreSQL
-- ==================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS clinical;

CREATE SCHEMA IF NOT EXISTS hospital;

CREATE SCHEMA IF NOT EXISTS analytics;

CREATE SCHEMA IF NOT EXISTS audit;

COMMIT;
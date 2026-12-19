-- One-time setup of the loan app's own role and databases, separate from the chat app.
-- Safe to re-run: it creates what is missing and resets the role's password to the given one.
-- Normally run through scripts\setup_db.ps1, which reads the password from .env.
-- Manually, as the postgres superuser:
--   psql -U postgres -h localhost -v app_password='<password from .env>' -f scripts/setup_db.sql
SELECT 'CREATE ROLE loan_app LOGIN'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'loan_app')\gexec

ALTER ROLE loan_app LOGIN PASSWORD :'app_password';

SELECT 'CREATE DATABASE loan_app OWNER loan_app'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'loan_app')\gexec

-- For the integration tests.
SELECT 'CREATE DATABASE loan_app_test OWNER loan_app'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'loan_app_test')\gexec

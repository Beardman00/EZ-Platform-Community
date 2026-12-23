-- Alleen voor een nieuw, leeg en geïsoleerd cluster. Stop bij bestaande rollen.
\set ON_ERROR_STOP on
CREATE ROLE ez_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE ROLE ez_migratie LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
CREATE DATABASE ez_data;
CREATE DATABASE ez_controle;
REVOKE CONNECT ON DATABASE postgres, template1, ez_data, ez_controle FROM PUBLIC;
GRANT CONNECT ON DATABASE ez_data TO ez_migratie, ez_app;
\connect ez_data
CREATE EXTENSION IF NOT EXISTS postgis;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
CREATE SCHEMA app AUTHORIZATION ez_migratie;
GRANT USAGE ON SCHEMA app TO ez_app;
ALTER DEFAULT PRIVILEGES FOR ROLE ez_migratie IN SCHEMA app GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO ez_app;
ALTER DEFAULT PRIVILEGES FOR ROLE ez_migratie IN SCHEMA app GRANT USAGE, SELECT ON SEQUENCES TO ez_app;
ALTER ROLE ez_app IN DATABASE ez_data SET search_path = app, public;
ALTER ROLE ez_migratie IN DATABASE ez_data SET search_path = app, public;
SELECT postgis_full_version();
SELECT has_database_privilege('ez_app','ez_data','CONNECT') AS moet_waar,
       has_database_privilege('ez_app','ez_controle','CONNECT') AS moet_onwaar;

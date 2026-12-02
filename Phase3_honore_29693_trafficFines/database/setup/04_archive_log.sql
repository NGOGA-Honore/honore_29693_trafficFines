-- ============================================================================
-- File     : 04_archive_log.sql
-- Phase    : III - Database (PDB) creation, Task 4: archive logging
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : SYS AS SYSDBA, in the root container (CDB$ROOT)
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR A SINGLE PDB
-- All the PDBs of a container database (CDB) share one set of online redo log files and
-- one control file, so the redo of every PDB is written into the same redo stream.
-- ARCHIVELOG mode decides whether those shared redo logs are copied to the archive
-- before they are reused, so it is a property of the whole CDB (V$DATABASE.LOG_MODE).
-- It is changed from the root with SYSDBA, with the CDB mounted, so the whole CDB must
-- be restarted. A single PDB cannot have a mode of its own.

ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME

-- Check and show the current archive log mode.
COLUMN name FORMAT A12
COLUMN log_mode FORMAT A14
SELECT name, cdb, log_mode FROM v$database;

-- Same information as the SQL*Plus command ARCHIVE LOG LIST, written as queries so that
-- it also works in the SQL Developer script runner.
SELECT archiver, status FROM v$instance;
COLUMN name FORMAT A30
COLUMN value FORMAT A60
SELECT name, value
FROM   v$parameter
WHERE  name IN ('db_recovery_file_dest', 'db_recovery_file_dest_size', 'log_archive_dest_1');

-- ----------------------------------------------------------------------------
-- LOCAL INSTALLATION ONLY. Do NOT run these steps on the shared lab server.
-- To enable ARCHIVELOG mode on my own computer: remove the leading "-- " from the
-- lines below and run them one by one in SQL*Plus (SHUTDOWN and STARTUP do not work in
-- the SQL Developer script runner) as SYS AS SYSDBA. They restart the whole CDB.
-- My PDB opens again by itself because its state was saved in 01.
-- ----------------------------------------------------------------------------
-- SHUTDOWN IMMEDIATE
-- STARTUP MOUNT
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- SHOW PDBS
-- SELECT name, log_mode FROM v$database;
-- ARCHIVE LOG LIST
--
-- Archived logs go to the fast recovery area. If ARCHIVE LOG LIST shows no destination,
-- check it first with:  SHOW PARAMETER db_recovery_file_dest

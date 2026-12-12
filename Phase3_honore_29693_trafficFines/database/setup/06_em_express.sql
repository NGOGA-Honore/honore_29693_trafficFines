-- ============================================================================
-- File     : 06_em_express.sql
-- Phase    : III - Database (PDB) creation, Task 5: Enterprise Manager Express
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : SYS AS SYSDBA (the script moves into my PDB)
-- HTTPS port: 55xx with xx = last two digits of student ID 29693, so 5593
-- ============================================================================
SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name = 'wed_29693_honore_traffic_db'

-- EM Express is available in Oracle 12c to 19c and in Oracle Database XE 21c (it works on
-- my own installation, Oracle XE 21c). If it is not available on another version, use the
-- SQL Developer DBA panel instead (View > DBA, connect as honore_admin, then open
-- Storage > Tablespaces).
SELECT version FROM v$instance;

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

-- Give my PDB its own HTTPS port for EM Express.
BEGIN
  DBMS_XDB_CONFIG.SETHTTPSPORT(5593);
END;
/

-- Register the XDB service with the listener so the port answers.
ALTER SYSTEM REGISTER;

-- Check the port.
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS https_port FROM dual;

-- Then, in a browser:  https://localhost:5593/em
--   User name : honore_admin     Password : <your_password>     Container name : leave empty
-- The browser warns about the certificate: choose to continue.
--
-- If the page does not open, check the XDB dispatcher (it should mention XDB):
--   SHOW PARAMETER dispatchers
-- If it still does not open on my own computer, a CDB-wide "global" port may be taking
-- priority over the PDB port. On my OWN installation only, as SYS in CDB$ROOT, run:
--   EXEC DBMS_XDB_CONFIG.SETGLOBALPORTENABLED(FALSE);
-- Do not run this on the shared lab server: it changes EM Express for every student.

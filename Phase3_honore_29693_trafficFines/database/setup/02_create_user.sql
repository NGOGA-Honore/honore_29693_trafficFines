-- ============================================================================
-- File     : 02_create_user.sql
-- Phase    : III - Database (PDB) creation, Task 2: create the PDB admin user
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : SYS AS SYSDBA (the script moves into my PDB)
-- ============================================================================
SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name = 'wed_29693_honore_traffic_db'

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

-- Username: firstname_admin. Password: my first name.
-- The password is a lab-only convention. A weak password like this must never be used
-- on a real system.
-- If this fails with ORA-28003 (password too simple), the lab server enforces a password
-- rule. Ask the instructor, or for this PDB only run:
--   ALTER PROFILE DEFAULT LIMIT PASSWORD_VERIFY_FUNCTION NULL;
-- The password is typed when the script runs; it is not stored in GitHub.
SET VERIFY OFF
ACCEPT admin_password CHAR PROMPT 'Password for honore_admin: ' HIDE
CREATE USER honore_admin IDENTIFIED BY "&&admin_password";

-- The DBA role inside my PDB (not in the root).
GRANT DBA TO honore_admin;

-- The default and temporary tablespaces and the quotas are set in 03_tablespaces.sql,
-- once the tablespaces exist.

COLUMN username FORMAT A15
COLUMN account_status FORMAT A15
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'HONORE_ADMIN';

COLUMN grantee FORMAT A15
COLUMN granted_role FORMAT A15
SELECT grantee, granted_role FROM dba_role_privs WHERE grantee = 'HONORE_ADMIN';

-- To prove the connection (Task 2 screenshot), connect as the new user to the PDB:
--   sqlplus honore_admin/<your_password>@//localhost:1521/wed_29693_honore_traffic_db
-- then run:  SHOW USER   and   SHOW CON_NAME
-- 05_verify.sql also connects this way and prints the user, the PDB and the date.

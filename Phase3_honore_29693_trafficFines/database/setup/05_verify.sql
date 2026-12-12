-- ============================================================================
-- File     : 05_verify.sql
-- Phase    : III - Database (PDB) creation, Task 6: verification
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : any user; the script connects as honore_admin to my PDB
-- Output   : 05_verify_output.txt (saved in the folder where SQL*Plus was started)
-- ============================================================================
SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100
SET TRIMSPOOL ON

DEFINE pdb_name  = 'wed_29693_honore_traffic_db'
DEFINE host_port = 'localhost:1521'

SPOOL 05_verify_output.txt

-- Connect as my admin user to my PDB (Task 2 evidence). If this line fails in SQL
-- Developer, connect to the PDB as honore_admin first and delete this line.
-- The password is typed when the script runs; it is not stored in GitHub.
ACCEPT admin_password CHAR PROMPT 'Password for honore_admin: ' HIDE
CONNECT honore_admin/"&&admin_password"@//&host_port/&pdb_name

-- 1. Who, where and when: this is the evidence line for the screenshot.
COLUMN pdb_name FORMAT A36
COLUMN connected_user FORMAT A16
COLUMN run_at FORMAT A40
SELECT SYS_CONTEXT('USERENV', 'CON_NAME')     AS pdb_name,
       SYS_CONTEXT('USERENV', 'SESSION_USER') AS connected_user,
       TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS TZR') AS run_at
FROM   dual;

-- 2. My PDB exists and is open.
COLUMN name FORMAT A36
COLUMN open_mode FORMAT A12
SELECT name, open_mode, restricted FROM v$pdbs;

-- 3. The admin user's default and temporary tablespaces.
COLUMN username FORMAT A15
COLUMN default_tablespace FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'HONORE_ADMIN';

-- 3b. The quotas of the admin user (-1 means unlimited).
COLUMN quota FORMAT A12
SELECT tablespace_name, DECODE(max_bytes, -1, 'UNLIMITED', TO_CHAR(max_bytes)) AS quota
FROM   dba_ts_quotas
WHERE  username = 'HONORE_ADMIN'
ORDER  BY tablespace_name;

-- 4. Each tablespace: size, autoextend, next size and maximum size.
COLUMN tablespace_name FORMAT A16
COLUMN file_type FORMAT A9
COLUMN file_name FORMAT A60
SELECT f.tablespace_name,
       'DATAFILE' AS file_type,
       f.file_name,
       ROUND(f.bytes / 1048576)                       AS size_mb,
       f.autoextensible,
       ROUND(f.increment_by * t.block_size / 1048576) AS next_mb,
       ROUND(f.maxbytes / 1048576)                    AS max_mb
FROM   dba_data_files f
JOIN   dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE  f.tablespace_name IN ('TRAFFIC_DATA', 'TRAFFIC_IDX')
UNION ALL
SELECT f.tablespace_name,
       'TEMPFILE',
       f.file_name,
       ROUND(f.bytes / 1048576),
       f.autoextensible,
       ROUND(f.increment_by * t.block_size / 1048576),
       ROUND(f.maxbytes / 1048576)
FROM   dba_temp_files f
JOIN   dba_tablespaces t ON t.tablespace_name = f.tablespace_name
WHERE  f.tablespace_name = 'TRAFFIC_TEMP'
ORDER  BY 1;

-- 5. The archive log mode of the database (a CDB setting, so it is the same in every PDB).
COLUMN log_mode FORMAT A14
SELECT name, log_mode FROM v$database;

SPOOL OFF

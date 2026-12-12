-- ============================================================================
-- File     : 03_tablespaces.sql
-- Phase    : III - Database (PDB) creation, Task 3: configure tablespaces
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : SYS AS SYSDBA (the script moves into my PDB)
-- Project short name used in the tablespace names: traffic
-- ============================================================================
SET ECHO ON
SET VERIFY OFF
SET LINESIZE 200
SET PAGESIZE 100

DEFINE pdb_name = 'wed_29693_honore_traffic_db'

ALTER SESSION SET CONTAINER = &pdb_name;
SHOW CON_NAME

-- Put the new files in the same folder as the PDB's own SYSTEM file.
COLUMN data_dir NEW_VALUE data_dir NOPRINT
SELECT REGEXP_SUBSTR(file_name, '^.*[/\\]') AS data_dir
FROM   dba_data_files
WHERE  tablespace_name = 'SYSTEM';

-- Data tablespace: 100M, autoextend on next 10M, maximum 1G.
CREATE TABLESPACE traffic_data
  DATAFILE '&data_dir.traffic_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace: 50M, autoextend on next 10M, maximum 500M.
CREATE TABLESPACE traffic_idx
  DATAFILE '&data_dir.traffic_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace: 50M, autoextend on next 10M, maximum 500M.
CREATE TEMPORARY TABLESPACE traffic_temp
  TEMPFILE '&data_dir.traffic_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- The admin user: data tablespace as default, temporary tablespace as temporary,
-- unlimited quota on the data and index tablespaces.
ALTER USER honore_admin
  DEFAULT TABLESPACE traffic_data
  TEMPORARY TABLESPACE traffic_temp
  QUOTA UNLIMITED ON traffic_data
  QUOTA UNLIMITED ON traffic_idx;

COLUMN username FORMAT A15
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users
WHERE  username = 'HONORE_ADMIN';

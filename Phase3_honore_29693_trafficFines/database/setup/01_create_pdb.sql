-- ============================================================================
-- File     : 01_create_pdb.sql
-- Phase    : III - Database (PDB) creation, Task 1: create, open and save the PDB
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Course   : INSY 8311 - Database Development with PL/SQL
-- Run as   : SYS AS SYSDBA, in the root container (CDB$ROOT)
-- PDB name : GroupName_StudentID_FirstName_ProjectName_DB, here
--            wed_29693_honore_traffic_db (30 characters or fewer)
-- ============================================================================
-- The password is typed when the script runs; it is not stored in GitHub.
SET VERIFY OFF
ACCEPT pdbadmin_password CHAR PROMPT 'Password for pdbadmin: ' HIDE
SET ECHO ON
SET VERIFY OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET PAGESIZE 100

-- The only value to edit in this file is wed, here and in the header above.
DEFINE pdb_name = 'wed_29693_honore_traffic_db'

-- Make sure we are in the root container of the CDB.
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME

-- Create the PDB from the seed. Oracle needs one admin user to create a PDB: this
-- is a technical account (pdbadmin). My own admin user, honore_admin, is created in 02.
-- The block checks the naming rule, finds the seed folder and builds the statement,
-- so it works whatever the Oracle install path is.
DECLARE
  v_pdb       CONSTANT VARCHAR2(30) := '&pdb_name';
  v_omf       VARCHAR2(512);
  v_seed_file VARCHAR2(512);
  v_seed_dir  VARCHAR2(512);
  v_new_dir   VARCHAR2(512);
  v_sql       VARCHAR2(4000);
BEGIN
  IF NOT REGEXP_LIKE(v_pdb, '^[[:lower:]][[:lower:][:digit:]_]*$', 'c') THEN
    RAISE_APPLICATION_ERROR(-20001,
      'PDB name must have lowercase letters, digits and underscores only and start with a letter. '
      || 'Did you replace wed with your group name?');
  END IF;
  IF LENGTH(v_pdb) > 30 THEN
    RAISE_APPLICATION_ERROR(-20002,
      'PDB name is longer than 30 characters (' || LENGTH(v_pdb) || '). Use a shorter group name.');
  END IF;

  SELECT MAX(value) INTO v_omf FROM v$parameter WHERE name = 'db_create_file_dest';
  SELECT MIN(name)  INTO v_seed_file FROM v$datafile WHERE con_id = 2;   -- con_id 2 = PDB$SEED

  v_seed_dir := REGEXP_SUBSTR(v_seed_file, '^.*[/\\]');                   -- folder of the seed files
  v_new_dir  := REGEXP_REPLACE(v_seed_dir, 'pdbseed', v_pdb, 1, 0, 'i');  -- folder of the new PDB

  v_sql := 'CREATE PLUGGABLE DATABASE ' || v_pdb
        || ' ADMIN USER pdbadmin IDENTIFIED BY "&&pdbadmin_password"';
  IF v_new_dir <> v_seed_dir THEN
    v_sql := v_sql || ' FILE_NAME_CONVERT = (''' || v_seed_dir || ''', ''' || v_new_dir || ''')';
  ELSIF v_omf IS NULL THEN
    RAISE_APPLICATION_ERROR(-20003,
      'Could not work out the seed folder. Run: SELECT name FROM v$datafile WHERE con_id = 2; '
      || 'then add FILE_NAME_CONVERT by hand (see the comment at the end of this script).');
  END IF;

  DBMS_OUTPUT.PUT_LINE('Running: ' || v_sql);
  EXECUTE IMMEDIATE v_sql;
END;
/

-- Open the PDB and save its state so it opens automatically after a restart of the CDB.
ALTER PLUGGABLE DATABASE &pdb_name OPEN;
ALTER PLUGGABLE DATABASE &pdb_name SAVE STATE;

-- Check: the PDB exists, is open, and its state is saved.
COLUMN name FORMAT A40
COLUMN open_mode FORMAT A12
SELECT name, open_mode, restricted FROM v$pdbs WHERE name = UPPER('&pdb_name');

COLUMN con_name FORMAT A40
COLUMN state FORMAT A10
SELECT con_name, state FROM dba_pdb_saved_states WHERE con_name = UPPER('&pdb_name');

-- If the CREATE statement fails because Oracle cannot find the seed folder, run this
-- by hand with your own paths (find them with: SELECT name FROM v$datafile WHERE con_id = 2;):
--   CREATE PLUGGABLE DATABASE wed_29693_honore_traffic_db
--     ADMIN USER pdbadmin IDENTIFIED BY "<your_password>"
--     FILE_NAME_CONVERT = ('<seed folder>\pdbseed\', '<seed folder>\wed_29693_honore_traffic_db\');
-- To start again from nothing (only on your own PDB):
--   ALTER PLUGGABLE DATABASE wed_29693_honore_traffic_db CLOSE IMMEDIATE;
--   DROP PLUGGABLE DATABASE wed_29693_honore_traffic_db INCLUDING DATAFILES;

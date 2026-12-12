-- ============================================================================
-- File     : run_all.sql   (helper, not one of the numbered deliverable scripts)
-- Student  : NGOGA Honore            Student ID : 29693
-- Group    : wed
-- Project  : TrafficFineTrack (repository honore_29693_trafficFines)
-- Purpose  : runs all the Phase III scripts in the right order in one go.
-- Run from the folder that contains the database folder, as SYSDBA:
--     sqlplus / as sysdba @run_all.sql
-- ============================================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

PROMPT ===== 01 create the PDB =====
@database/setup/01_create_pdb.sql
PROMPT ===== 02 create the admin user =====
@database/setup/02_create_user.sql
PROMPT ===== 03 tablespaces =====
@database/setup/03_tablespaces.sql
PROMPT ===== 04 archive log mode (shows it only) =====
@database/setup/04_archive_log.sql
PROMPT ===== 06 EM Express port =====
@database/setup/06_em_express.sql
PROMPT ===== 05 verification =====
@database/setup/05_verify.sql
PROMPT ===== all scripts finished: read the output above for any ORA- error =====
EXIT

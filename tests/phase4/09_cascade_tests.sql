-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 09_cascade_tests.sql
-- Purpose    : Demonstrate the three delete rules: CASCADE, SET NULL
--              and NO ACTION. Everything is rolled back at the end.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET VERIFY OFF
SHOW CON_NAME
WHENEVER SQLERROR CONTINUE

-- ===== A. ON DELETE CASCADE: fk_violation_stop =====
-- Pick a stop with 2+ violations and no fine (fines protect violations).
COLUMN test_stop NEW_VALUE test_stop
SELECT MIN(v.stop_id) AS test_stop
FROM   violation v
WHERE  NOT EXISTS (SELECT 1 FROM fine f JOIN violation v2 ON v2.violation_id = f.violation_id
                   WHERE v2.stop_id = v.stop_id)
GROUP  BY v.stop_id HAVING COUNT(*) >= 2
FETCH FIRST 1 ROWS ONLY;

SELECT COUNT(*) AS violations_before FROM violation WHERE stop_id = &test_stop;
DELETE FROM stop WHERE stop_id = &test_stop;
SELECT COUNT(*) AS violations_after  FROM violation WHERE stop_id = &test_stop;
-- Expected: violations_after = 0 (child rows deleted with the stop)

-- ===== B. ON DELETE SET NULL: fk_stop_agency_unit =====
COLUMN test_unit NEW_VALUE test_unit
SELECT unit_id AS test_unit FROM agency_unit WHERE unit_name = 'Headquarters and Special Operations';

SELECT COUNT(*) AS stops_of_unit_before FROM stop WHERE unit_id = &test_unit;
SELECT COUNT(*) AS stops_without_unit_before FROM stop WHERE unit_id IS NULL;
DELETE FROM agency_unit WHERE unit_id = &test_unit;
SELECT COUNT(*) AS stops_of_unit_after FROM stop WHERE unit_id = &test_unit;
SELECT COUNT(*) AS stops_without_unit_after FROM stop WHERE unit_id IS NULL;
-- Expected: the stops stay, their unit_id becomes NULL

-- ===== C. NO ACTION: fk_vehicle_driver, fk_payment_fine =====
SELECT COUNT(*) AS vehicles_of_driver_1 FROM vehicle WHERE driver_id = 1;
DELETE FROM driver WHERE driver_id = 1;
-- Expected: ORA-02292 integrity constraint (HONORE_ADMIN.FK_VEHICLE_DRIVER) violated - child record found

DELETE FROM fine WHERE fine_id = (SELECT MIN(fine_id) FROM payment);
-- Expected: ORA-02292 (FK_PAYMENT_FINE): a fine with payments cannot be deleted

ROLLBACK;

-- After ROLLBACK everything is back
SELECT COUNT(*) AS violations_of_test_stop FROM violation WHERE stop_id = &test_stop;
SELECT COUNT(*) AS stops_of_unit           FROM stop      WHERE unit_id = &test_unit;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;

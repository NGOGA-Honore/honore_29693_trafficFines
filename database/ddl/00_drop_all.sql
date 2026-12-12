-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase IV   : 00_drop_all.sql   (OPTIONAL - only to start again)
-- Purpose    : Drop every TrafficFineTrack object of honore_admin so the
--              Phase IV, V and VI scripts can be run again from zero.
--              WARNING: deletes all project data in this schema only.
--              It does not touch other users or other PDBs.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SET SERVEROUTPUT ON
SHOW CON_NAME
SHOW USER

DECLARE
  PROCEDURE drop_obj (p_sql IN VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    DBMS_OUTPUT.PUT_LINE('done: ' || p_sql);
  EXCEPTION
    WHEN OTHERS THEN
      -- -942 table/view missing, -4043 object missing, -1918 user missing,
      -- -1919 role missing, -2289 sequence missing
      IF SQLCODE NOT IN (-942, -4043, -1918, -1919, -2289) THEN RAISE; END IF;
  END;
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'WED_29693_HONORE_TRAFFIC_DB'
     OR USER <> 'HONORE_ADMIN' THEN
    RAISE_APPLICATION_ERROR(-20999, 'Wrong PDB or user: nothing was dropped.');
  END IF;
  -- Phase VI and V objects (if present)
  FOR r IN (SELECT object_type, object_name FROM user_objects
            WHERE  object_type IN ('PACKAGE','PROCEDURE','FUNCTION','VIEW','TYPE')
            ORDER  BY DECODE(object_type,'VIEW',1,'PACKAGE',2,3)) LOOP
    drop_obj('DROP ' || r.object_type || ' ' || r.object_name);
  END LOOP;
  FOR t IN (SELECT column_value AS tname FROM TABLE(sys.odcivarchar2list(
              'PAYMENT','FINE','VIOLATION','STOP','VEHICLE','DRIVER',
              'VIOLATION_TYPE','AGENCY_UNIT','FINE_STATUS','PAYMENT_CHANNEL',
              'SYSTEM_PARAMETER','AUDIT_LOG','HOLIDAYS','TEST_RESULT',
              'STG_TRAFFIC_CLEAN','STG_CLEAN_LOG','STG_TRAFFIC_RAW'))) LOOP
    drop_obj('DROP TABLE ' || t.tname || ' CASCADE CONSTRAINTS PURGE');
  END LOOP;
END;
/
SELECT object_type, COUNT(*) AS objects_left FROM user_objects GROUP BY object_type;

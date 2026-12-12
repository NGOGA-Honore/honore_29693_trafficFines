-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 00_test_setup.sql
-- Purpose    : Test framework: table TEST_RESULT and procedure
--              prc_record_test. Each test writes one row with its input,
--              the expected result, the actual result and PASS/FAIL.
--              prc_record_test is an AUTONOMOUS TRANSACTION, so a test row
--              stays saved even when the test data is rolled back.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE TABLE test_result (
  test_id      VARCHAR2(10)  CONSTRAINT nn_test_result_test_id NOT NULL,
  object_name  VARCHAR2(60)  CONSTRAINT nn_test_result_object_name NOT NULL,
  test_type    VARCHAR2(10)  CONSTRAINT nn_test_result_test_type NOT NULL,
  input_text   VARCHAR2(200),
  expected     VARCHAR2(300),
  actual       VARCHAR2(300),
  result       VARCHAR2(4)   CONSTRAINT nn_test_result_result NOT NULL,
  run_at       DATE          DEFAULT SYSDATE CONSTRAINT nn_test_result_run_at NOT NULL,
  CONSTRAINT pk_test_result PRIMARY KEY (test_id) USING INDEX TABLESPACE traffic_idx,
  CONSTRAINT ck_test_result_test_type CHECK (test_type IN ('NORMAL','EDGE','INVALID','TXN')),
  CONSTRAINT ck_test_result_result CHECK (result IN ('PASS','FAIL'))
) TABLESPACE traffic_data;

CREATE OR REPLACE PROCEDURE prc_record_test (
  p_test_id   IN test_result.test_id%TYPE,
  p_object    IN test_result.object_name%TYPE,
  p_type      IN test_result.test_type%TYPE,
  p_input     IN test_result.input_text%TYPE,
  p_expected  IN test_result.expected%TYPE,
  p_actual    IN test_result.actual%TYPE
)
IS
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_result test_result.result%TYPE;
BEGIN
  -- PASS when the actual result starts with the expected text
  v_result := CASE WHEN p_actual LIKE p_expected || '%' THEN 'PASS' ELSE 'FAIL' END;
  DELETE FROM test_result WHERE test_id = p_test_id;
  INSERT INTO test_result (test_id, object_name, test_type, input_text, expected, actual, result)
  VALUES (p_test_id, p_object, p_type, SUBSTR(p_input,1,200), SUBSTR(p_expected,1,300),
          SUBSTR(p_actual,1,300), v_result);
  COMMIT;
  DBMS_OUTPUT.PUT_LINE(RPAD(p_test_id, 6) || RPAD(v_result, 6) || p_object || ' | ' || p_actual);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20098, 'Test ' || p_test_id || ' could not be recorded: ' || SQLERRM);
END prc_record_test;
/
SHOW ERRORS PROCEDURE prc_record_test

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;

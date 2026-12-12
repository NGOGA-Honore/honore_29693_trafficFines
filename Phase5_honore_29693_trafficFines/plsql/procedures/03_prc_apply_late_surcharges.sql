-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 03_prc_apply_late_surcharges.sql
-- Purpose    : Batch job: add the late surcharge to every unpaid fine
--              that is past its due date on p_as_of and mark it OVERDUE.
--              Uses an EXPLICIT CURSOR with BULK COLLECT (LIMIT 200)
--              and FORALL, because the job touches hundreds of rows:
--              one bulk UPDATE per 200 rows instead of one per row.
--              IN OUT p_fines_updated: running count added to by each call.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE prc_apply_late_surcharges (
  p_as_of         IN     DATE,
  p_fines_updated IN OUT NUMBER
)
IS
  CURSOR c_late_fines (cp_as_of DATE) IS
    SELECT fine_id
    FROM   fine
    WHERE  status_code IN ('ISSUED', 'PARTPAID')
    AND    due_date < TRUNC(cp_as_of)
    AND    surcharge_amount = 0
    ORDER  BY fine_id;

  TYPE t_fine_ids IS TABLE OF fine.fine_id%TYPE;
  v_ids      t_fine_ids;
  v_late_fee fine.surcharge_amount%TYPE;
  c_batch    CONSTANT PLS_INTEGER := 200;
BEGIN
  IF p_as_of IS NULL THEN
    RAISE_APPLICATION_ERROR(-20013, 'The as-of date is required.');
  END IF;
  p_fines_updated := NVL(p_fines_updated, 0);
  v_late_fee := TO_NUMBER(fn_get_param('late_fee'));

  OPEN c_late_fines(p_as_of);
  LOOP
    FETCH c_late_fines BULK COLLECT INTO v_ids LIMIT c_batch;
    EXIT WHEN v_ids.COUNT = 0;

    FORALL i IN 1 .. v_ids.COUNT
      UPDATE fine
      SET    surcharge_amount = v_late_fee,
             status_code      = 'OVERDUE'
      WHERE  fine_id = v_ids(i);

    p_fines_updated := p_fines_updated + SQL%ROWCOUNT;
  END LOOP;
  CLOSE c_late_fines;
EXCEPTION
  WHEN VALUE_ERROR THEN
    IF c_late_fines%ISOPEN THEN CLOSE c_late_fines; END IF;
    RAISE_APPLICATION_ERROR(-20014, 'Business rule late_fee is not a number.');
  WHEN OTHERS THEN
    IF c_late_fines%ISOPEN THEN CLOSE c_late_fines; END IF;
    RAISE;
END prc_apply_late_surcharges;
/
SHOW ERRORS PROCEDURE prc_apply_late_surcharges

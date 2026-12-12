-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 04_unit_share_and_ntile.sql
-- Purpose    : Window functions RATIO_TO_REPORT, ROW_NUMBER and NTILE.
-- Question   : Which unit issues the largest share of citations, and how
--              do the units split into a top, middle and bottom group?
-- Decision   : Balance staff and equipment between district units.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME
COLUMN unit_name FORMAT A48
SELECT ROW_NUMBER() OVER (ORDER BY citations DESC)           AS position,
       unit_name,
       citations,
       ROUND(100 * RATIO_TO_REPORT(citations) OVER (), 1)    AS pct_of_citations,
       NTILE(3) OVER (ORDER BY citations DESC)               AS group_1_top_3_bottom
FROM  (SELECT NVL(au.unit_name, '(no unit)') AS unit_name, COUNT(*) AS citations
       FROM   violation v
       JOIN   stop s ON s.stop_id = v.stop_id
       LEFT JOIN agency_unit au ON au.unit_id = s.unit_id
       WHERE  v.violation_kind = 'CITATION'
       GROUP  BY NVL(au.unit_name, '(no unit)'))
ORDER  BY position;

COLUMN pdb_name FORMAT A30
COLUMN db_user FORMAT A15
COLUMN run_at FORMAT A20
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb_name, USER AS db_user,
       TO_CHAR(SYSDATE,'YYYY-MM-DD HH24:MI:SS') AS run_at FROM dual;

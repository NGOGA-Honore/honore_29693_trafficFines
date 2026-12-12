-- ============================================================
-- Name       : NGOGA Honore
-- Student ID : 29693
-- Group      : wed
-- Project    : TrafficFineTrack
-- Phase V   : 05_fn_channel_is_active.sql
-- Purpose    : VALIDATION / LOOKUP function. Returns Y when the payment
--              channel exists and is active, N when it exists but is
--              closed. Raises an error when the code is unknown.
--              Called by prc_record_payment.
-- Run as     : honore_admin in PDB wed_29693_honore_traffic_db
-- ============================================================
SET ECHO ON
SHOW CON_NAME
CREATE OR REPLACE FUNCTION fn_channel_is_active (
  p_channel_code IN payment_channel.channel_code%TYPE
) RETURN payment_channel.is_active%TYPE
IS
  v_active payment_channel.is_active%TYPE;
BEGIN
  SELECT is_active
  INTO   v_active
  FROM   payment_channel
  WHERE  channel_code = UPPER(TRIM(p_channel_code));
  RETURN v_active;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Payment channel "' || p_channel_code || '" does not exist.');
END fn_channel_is_active;
/
SHOW ERRORS FUNCTION fn_channel_is_active

-- ============================================================
-- Script   : 07_pr_register_client.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Procedure: register a new client (reception task). Parameters: 4 IN (email optional), 1 OUT (the new id).
-- Tidies the input (trims spaces, removes spaces inside the phone, lower-cases the email) and turns the
-- database errors for duplicates and bad formats into messages the receptionist can understand.
-- The procedure does not COMMIT: the calling program (APEX page process, test script) decides.


CREATE OR REPLACE PROCEDURE pr_register_client (
  p_first_name IN  client.first_name%TYPE,
  p_last_name  IN  client.last_name%TYPE,
  p_phone      IN  client.phone%TYPE,
  p_email      IN  client.email%TYPE DEFAULT NULL,
  p_client_id  OUT client.client_id%TYPE
)
IS
  e_check_violated EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violated, -2290);        -- ORA-02290: a CHECK constraint failed

  v_first client.first_name%TYPE;
  v_last  client.last_name%TYPE;
  v_phone client.phone%TYPE;
  v_email client.email%TYPE;
BEGIN
  p_client_id := NULL;

  v_first := TRIM(p_first_name);
  v_last  := TRIM(p_last_name);
  v_phone := REPLACE(TRIM(p_phone), ' ', '');
  v_email := LOWER(TRIM(p_email));

  IF v_first IS NULL OR v_last IS NULL THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'First name and last name are required.');
  END IF;
  IF v_phone IS NULL THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'A phone number is required.');
  END IF;

  INSERT INTO client (first_name, last_name, phone, email)
  VALUES (v_first, v_last, v_phone, v_email)
  RETURNING client_id INTO p_client_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN                              -- ORA-00001
    p_client_id := NULL;
    IF INSTR(UPPER(SQLERRM), 'UQ_CLIENT_EMAIL') > 0 THEN
      RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_duplicate,
        'A client with the email ' || v_email || ' is already registered.');
    ELSE
      RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_duplicate,
        'A client with the phone number ' || v_phone || ' is already registered.');
    END IF;
  WHEN e_check_violated THEN
    p_client_id := NULL;
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input,
      'The phone number must have 9 to 14 digits (a leading + is allowed), and an email, if given, must contain @ and a dot.');
END pr_register_client;
/
SHOW ERRORS

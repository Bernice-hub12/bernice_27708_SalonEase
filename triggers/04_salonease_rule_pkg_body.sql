-- ============================================================
-- Script   : 04_salonease_rule_pkg_body.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- Package BODY of the weekday/holiday rule. Run after 03 (it calls fn_restricted_reason).
-- pr_log_attempt is an AUTONOMOUS TRANSACTION: it commits only its own insert into AUDIT_LOG. That is how a DENIED
-- attempt stays in the log even though the refused statement is cancelled and the caller's transaction is rolled back.
-- If writing the log fails, the error is NOT swallowed: the action fails too (it is better to refuse than to act unlogged).


CREATE OR REPLACE PACKAGE BODY salonease_rule_pkg AS

  g_test_date DATE;      -- NULL = use the real clock. Lives only in the current session.

  FUNCTION fn_today RETURN DATE
  IS
  BEGIN
    RETURN TRUNC(NVL(g_test_date, SYSDATE));
  END fn_today;

  PROCEDURE pr_set_test_date (p_date IN DATE)
  IS
  BEGIN
    IF p_date IS NULL THEN
      RAISE_APPLICATION_ERROR(gc_err_bad_date, 'Give the date to pretend it is today.');
    END IF;
    g_test_date := TRUNC(p_date);
  END pr_set_test_date;

  PROCEDURE pr_clear_test_date
  IS
  BEGIN
    g_test_date := NULL;
  END pr_clear_test_date;

  PROCEDURE pr_log_attempt (
    p_table     IN audit_log.table_name%TYPE,
    p_operation IN audit_log.operation%TYPE,
    p_result    IN audit_log.result%TYPE,
    p_reason    IN audit_log.reason%TYPE DEFAULT NULL,
    p_rows      IN audit_log.rows_affected%TYPE DEFAULT NULL,
    p_details   IN audit_log.details%TYPE DEFAULT NULL
  )
  IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO audit_log (db_user, os_user, host, rule_date, table_name, operation, result, reason, rows_affected, details)
    VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'),
            SYS_CONTEXT('USERENV', 'OS_USER'),
            SYS_CONTEXT('USERENV', 'HOST'),
            fn_today,
            p_table, p_operation, p_result,
            SUBSTR(p_reason, 1, 200), p_rows, SUBSTR(p_details, 1, 400));
    COMMIT;                                        -- commits ONLY this insert, not the caller's work
  END pr_log_attempt;

  PROCEDURE pr_enforce (
    p_table       IN audit_log.table_name%TYPE,
    p_operation   IN audit_log.operation%TYPE,
    p_log_allowed IN BOOLEAN DEFAULT TRUE
  )
  IS
    v_reason audit_log.reason%TYPE;
  BEGIN
    v_reason := fn_restricted_reason;

    IF v_reason IS NOT NULL THEN
      pr_log_attempt(p_table, p_operation, 'DENIED', v_reason);
      RAISE_APPLICATION_ERROR(gc_err_denied,
        'DENIED: ' || p_operation || ' on ' || p_table || ' is not allowed today - ' || v_reason
        || '. Employees can change data only on Saturdays and Sundays that are not public holidays.');
    ELSIF p_log_allowed THEN
      pr_log_attempt(p_table, p_operation, 'ALLOWED');
    END IF;
  END pr_enforce;

END salonease_rule_pkg;
/
SHOW ERRORS

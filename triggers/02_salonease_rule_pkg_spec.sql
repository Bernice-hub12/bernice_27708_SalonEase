-- ============================================================
-- Script   : 02_salonease_rule_pkg_spec.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- Package SPECIFICATION of the weekday/holiday rule: the clock used by the rule (with a test override),
-- the audit logger and the enforcement procedure that every trigger calls. Run after 01.
-- pr_set_test_date and pr_clear_test_date are ADMIN tools for testing: only the owner gets EXECUTE on this package,
-- so employees cannot move the clock to get around the rule.


CREATE OR REPLACE PACKAGE salonease_rule_pkg AS

  gc_err_denied     CONSTANT PLS_INTEGER := -20100;   -- DML refused by the weekday/holiday rule
  gc_err_protected  CONSTANT PLS_INTEGER := -20102;   -- someone tried to change or delete the audit log
  gc_err_bad_date   CONSTANT PLS_INTEGER := -20103;   -- test date missing
  ex_dml_denied     EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_dml_denied, -20100);

  -- The date the rule judges: today, or the test date if the administrator set one in this session.
  FUNCTION fn_today RETURN DATE;

  -- Testing aid (administrator only): pretend today is p_date in THIS session. Lasts until cleared or the session ends.
  PROCEDURE pr_set_test_date (p_date IN DATE);
  PROCEDURE pr_clear_test_date;

  -- Writes one row in AUDIT_LOG in its OWN transaction (AUTONOMOUS), so the row stays even when the caller rolls back.
  PROCEDURE pr_log_attempt (
    p_table     IN audit_log.table_name%TYPE,
    p_operation IN audit_log.operation%TYPE,
    p_result    IN audit_log.result%TYPE,
    p_reason    IN audit_log.reason%TYPE DEFAULT NULL,
    p_rows      IN audit_log.rows_affected%TYPE DEFAULT NULL,
    p_details   IN audit_log.details%TYPE DEFAULT NULL
  );

  -- Called by every trigger. DENIED: logs the attempt and raises ORA-20100 with a clear message.
  -- ALLOWED: logs it, unless p_log_allowed is FALSE (the compound trigger logs allowed attempts itself, with row counts).
  PROCEDURE pr_enforce (
    p_table       IN audit_log.table_name%TYPE,
    p_operation   IN audit_log.operation%TYPE,
    p_log_allowed IN BOOLEAN DEFAULT TRUE
  );

END salonease_rule_pkg;
/
SHOW ERRORS

-- ============================================================
-- Script   : 06_trg_booking_compound.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- TASK 3 (compound trigger) on BOOKING, the main table. One trigger with three timing points sharing the same variables:
--   BEFORE STATEMENT : check the weekday/holiday rule ONCE for the whole statement (denied -> logged and refused).
--   AFTER EACH ROW   : only counts the rows and remembers what happened to the first one (no table access, so no
--                      "table is mutating" error).
--   AFTER STATEMENT  : writes ONE audit row for the statement with the number of rows changed and, for a single booking,
--                      what changed (for example "booking 12: status BOOKED -> CANCELLED"). This records who cancelled
--                      or completed an appointment.
-- With only simple triggers, a row-level trigger would write one audit row per changed row (a 500-row update = 500 rows),
-- and the row counter could not be kept between the row trigger and the statement trigger. The compound trigger keeps
-- the state in its own variables, so the log stays small and complete.


CREATE OR REPLACE TRIGGER trg_booking_compound
FOR INSERT OR UPDATE OR DELETE ON booking
COMPOUND TRIGGER

  v_operation audit_log.operation%TYPE;
  v_rows      PLS_INTEGER := 0;
  v_detail    audit_log.details%TYPE;

  BEFORE STATEMENT IS
  BEGIN
    v_operation := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_rows      := 0;
    v_detail    := NULL;
    salonease_rule_pkg.pr_enforce('BOOKING', v_operation, FALSE);   -- logs DENIED itself; ALLOWED is logged below
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    v_rows := v_rows + 1;
    IF v_rows = 1 THEN
      v_detail := CASE
        WHEN INSERTING THEN 'booking ' || :NEW.booking_id || ' created with status ' || :NEW.status
        WHEN UPDATING AND :OLD.status <> :NEW.status
                      THEN 'booking ' || :OLD.booking_id || ': status ' || :OLD.status || ' -> ' || :NEW.status
        WHEN UPDATING THEN 'booking ' || :OLD.booking_id || ' updated'
        ELSE 'booking ' || :OLD.booking_id || ' deleted (status ' || :OLD.status || ')'
      END;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    salonease_rule_pkg.pr_log_attempt(
      p_table     => 'BOOKING',
      p_operation => v_operation,
      p_result    => 'ALLOWED',
      p_rows      => v_rows,
      p_details   => v_detail || CASE WHEN v_rows > 1 THEN ' (and ' || (v_rows - 1) || ' more rows)' END);
  END AFTER STATEMENT;

END trg_booking_compound;
/
SHOW ERRORS

-- All protected tables and their triggers. Expect 8 simple rule triggers + 1 compound + the audit protection.
COL trigger_name FORMAT A32
COL table_name FORMAT A20
SELECT trigger_name, table_name, trigger_type, status FROM user_triggers ORDER BY table_name, trigger_name;

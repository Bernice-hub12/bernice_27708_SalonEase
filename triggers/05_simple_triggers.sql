-- ============================================================
-- Script   : 05_simple_triggers.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- TASK 3 (simple triggers): one statement-level BEFORE trigger on each of the 8 protected tables
-- (BOOKING has the compound trigger in script 06). Each one asks salonease_rule_pkg.pr_enforce whether today allows
-- the change: if not, the attempt is logged as DENIED and the statement is refused with ORA-20100 and a clear message;
-- if yes, the attempt is logged as ALLOWED. The rule is the same for every table, so all the logic lives in the package
-- and the triggers stay three lines long.
-- Also: trg_audit_log_protect makes the audit log tamper-proof (no UPDATE, no DELETE, not even for the administrator).
-- To clean test data out of the log: ALTER TRIGGER trg_audit_log_protect DISABLE; ... DELETE ...; ALTER TRIGGER ... ENABLE;


CREATE OR REPLACE TRIGGER trg_client_rule
BEFORE INSERT OR UPDATE OR DELETE ON client
BEGIN
  salonease_rule_pkg.pr_enforce('CLIENT',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_client_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_stylist_rule
BEFORE INSERT OR UPDATE OR DELETE ON stylist
BEGIN
  salonease_rule_pkg.pr_enforce('STYLIST',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_stylist_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_service_category_rule
BEFORE INSERT OR UPDATE OR DELETE ON service_category
BEGIN
  salonease_rule_pkg.pr_enforce('SERVICE_CATEGORY',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_service_category_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_service_rule
BEFORE INSERT OR UPDATE OR DELETE ON service
BEGIN
  salonease_rule_pkg.pr_enforce('SERVICE',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_service_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_booking_service_rule
BEFORE INSERT OR UPDATE OR DELETE ON booking_service
BEGIN
  salonease_rule_pkg.pr_enforce('BOOKING_SERVICE',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_booking_service_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_payment_rule
BEFORE INSERT OR UPDATE OR DELETE ON payment
BEGIN
  salonease_rule_pkg.pr_enforce('PAYMENT',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_payment_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_previous_visit_rule
BEFORE INSERT OR UPDATE OR DELETE ON previous_visit
BEGIN
  salonease_rule_pkg.pr_enforce('PREVIOUS_VISIT',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_previous_visit_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_client_history_rule
BEFORE INSERT OR UPDATE OR DELETE ON client_history
BEGIN
  salonease_rule_pkg.pr_enforce('CLIENT_HISTORY',
    CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END);
END trg_client_history_rule;
/
SHOW ERRORS

CREATE OR REPLACE TRIGGER trg_audit_log_protect
BEFORE UPDATE OR DELETE ON audit_log
BEGIN
  RAISE_APPLICATION_ERROR(salonease_rule_pkg.gc_err_protected,
    'The audit log cannot be changed or deleted. It is the permanent record of every attempt.');
END trg_audit_log_protect;
/
SHOW ERRORS

COL trigger_name FORMAT A32
COL table_name FORMAT A20
SELECT trigger_name, table_name, trigger_type, triggering_event, status
FROM user_triggers
WHERE trigger_name LIKE 'TRG\_%\_RULE' ESCAPE '\' OR trigger_name = 'TRG_AUDIT_LOG_PROTECT'
ORDER BY table_name;

-- ============================================================
-- Script   : 08_security_roles_users.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- TASK 6 (security approach, part 1): least privilege with roles, users, a password profile.
--   * Employees (reception) cannot touch the tables directly: they only get SELECT and EXECUTE on the PL/SQL procedures.
--     The procedures run with their owner's rights (AUTHID DEFINER, the default), so the data can be changed only through
--     the rules written there.
--   * The manager reads reports. The auditor reads the audit log. Nobody but the owner can change HOLIDAYS or the log.
--   * Nobody but the owner can run pr_set_test_date, so the weekday rule cannot be bypassed by moving the clock.
-- Run as bernice_admin in YOUR PDB, after Phase V, scripts 01-06 and 07_pr_search_clients.sql. Safe to run again.
-- LAB ONLY: the passwords are written in this file for the demonstration; a real system never stores them in a script.


SET ECHO ON

DECLARE
  PROCEDURE run (p_sql IN VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE IN (-1920, -1921, -2379) THEN NULL;      -- user, role or profile already exists
      ELSE RAISE; END IF;
  END run;
BEGIN
  run('CREATE PROFILE salon_staff_profile LIMIT FAILED_LOGIN_ATTEMPTS 5 PASSWORD_LOCK_TIME 1/24 PASSWORD_LIFE_TIME 90 SESSIONS_PER_USER 3 IDLE_TIME 30');

  run('CREATE ROLE salonease_employee_role');
  run('CREATE ROLE salonease_manager_role');
  run('CREATE ROLE salonease_auditor_role');

  run('CREATE USER salon_receptionist IDENTIFIED BY "Reception#27708" DEFAULT TABLESPACE salonease_data TEMPORARY TABLESPACE salonease_temp PROFILE salon_staff_profile QUOTA 0 ON salonease_data');
  run('CREATE USER salon_manager      IDENTIFIED BY "Manager#27708"   DEFAULT TABLESPACE salonease_data TEMPORARY TABLESPACE salonease_temp PROFILE salon_staff_profile QUOTA 0 ON salonease_data');
  run('CREATE USER salon_auditor      IDENTIFIED BY "Auditor#27708"   DEFAULT TABLESPACE salonease_data TEMPORARY TABLESPACE salonease_temp PROFILE salon_staff_profile QUOTA 0 ON salonease_data');
END;
/

GRANT CREATE SESSION TO salonease_employee_role, salonease_manager_role, salonease_auditor_role;

-- EMPLOYEE (receptionist): read what is needed at the desk; change data ONLY through the Phase V procedures.
GRANT SELECT ON client           TO salonease_employee_role;
GRANT SELECT ON stylist          TO salonease_employee_role;
GRANT SELECT ON service_category TO salonease_employee_role;
GRANT SELECT ON service          TO salonease_employee_role;
GRANT SELECT ON booking          TO salonease_employee_role;
GRANT SELECT ON booking_service  TO salonease_employee_role;
GRANT SELECT ON payment          TO salonease_employee_role;
GRANT SELECT ON holidays         TO salonease_employee_role;
GRANT SELECT ON vw_booking_details TO salonease_employee_role;
GRANT EXECUTE ON pr_register_client        TO salonease_employee_role;
GRANT EXECUTE ON pr_book_appointment       TO salonease_employee_role;
GRANT EXECUTE ON pr_complete_appointment   TO salonease_employee_role;
GRANT EXECUTE ON pr_cancel_appointment     TO salonease_employee_role;
GRANT EXECUTE ON pr_record_payment         TO salonease_employee_role;
GRANT EXECUTE ON pr_search_clients         TO salonease_employee_role;
GRANT EXECUTE ON fn_is_stylist_available   TO salonease_employee_role;
GRANT EXECUTE ON fn_is_valid_booking_time  TO salonease_employee_role;
GRANT EXECUTE ON fn_calc_booking_total     TO salonease_employee_role;
GRANT EXECUTE ON fn_get_service_price      TO salonease_employee_role;
GRANT EXECUTE ON fn_restricted_reason      TO salonease_employee_role;
GRANT EXECUTE ON fn_upcoming_holiday_count TO salonease_employee_role;

-- MANAGER: reads everything about the business and runs the reports; changes nothing.
GRANT SELECT ON client           TO salonease_manager_role;
GRANT SELECT ON stylist          TO salonease_manager_role;
GRANT SELECT ON service_category TO salonease_manager_role;
GRANT SELECT ON service          TO salonease_manager_role;
GRANT SELECT ON booking          TO salonease_manager_role;
GRANT SELECT ON booking_service  TO salonease_manager_role;
GRANT SELECT ON payment          TO salonease_manager_role;
GRANT SELECT ON previous_visit   TO salonease_manager_role;
GRANT SELECT ON client_history   TO salonease_manager_role;
GRANT SELECT ON holidays         TO salonease_manager_role;
GRANT SELECT ON vw_booking_details    TO salonease_manager_role;
GRANT SELECT ON vw_daily_revenue      TO salonease_manager_role;
GRANT SELECT ON vw_monthly_revenue    TO salonease_manager_role;
GRANT SELECT ON vw_service_popularity TO salonease_manager_role;
GRANT SELECT ON vw_noshow_bookings    TO salonease_manager_role;
GRANT EXECUTE ON salonease_pkg        TO salonease_manager_role;

-- AUDITOR: reads the audit log and the holiday list. Cannot see client or payment data.
GRANT SELECT ON audit_log        TO salonease_auditor_role;
GRANT SELECT ON vw_audit_summary TO salonease_auditor_role;
GRANT SELECT ON holidays         TO salonease_auditor_role;

GRANT salonease_employee_role TO salon_receptionist;
GRANT salonease_manager_role  TO salon_manager;
GRANT salonease_auditor_role  TO salon_auditor;

-- Check: who has which role (screenshot)
COL grantee FORMAT A22
COL granted_role FORMAT A28
SELECT grantee, granted_role FROM dba_role_privs
WHERE grantee IN ('SALON_RECEPTIONIST', 'SALON_MANAGER', 'SALON_AUDITOR') ORDER BY grantee;

-- Check: what each role may touch (screenshot)
COL role FORMAT A28
COL privilege FORMAT A10
COL table_name FORMAT A26
SELECT grantee AS role, privilege, table_name
FROM dba_tab_privs
WHERE grantee IN ('SALONEASE_EMPLOYEE_ROLE', 'SALONEASE_MANAGER_ROLE', 'SALONEASE_AUDITOR_ROLE')
ORDER BY grantee, privilege, table_name;

-- Check: the owner-only tools. Expect NO rows (nobody except the owner can run the test-date procedures).
SELECT grantee, privilege, table_name FROM dba_tab_privs
WHERE table_name = 'SALONEASE_RULE_PKG' AND grantee <> 'BERNICE_ADMIN';

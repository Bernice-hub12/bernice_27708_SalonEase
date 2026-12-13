-- ============================================================
-- Script   : 07_pr_search_clients.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- TASK 6 (security, part 2): a client search that is safe against SQL injection.
-- Where injection could happen: only where a SQL string is built at run time. All Phase V and VI code uses static SQL
-- (PL/SQL turns every variable into a bind variable), so it is safe. A search screen needs a variable ORDER BY, which forces
-- dynamic SQL, so it is the one place that needs care. Two defences:
--   1. VALUES (what the user typed) are passed as BIND variables (USING), never glued into the text;
--      the LIKE wildcards % _ \ typed by the user are escaped so they mean themselves.
--   2. IDENTIFIERS (the ORDER BY column) cannot be bound, so the user picks a WORD (NAME, PHONE, NEWEST) and the code maps
--      it to a fixed column list; anything else is rejected. Input length is limited as well.
-- Run as bernice_admin, after Phase V and BEFORE 08_security_roles_users.sql (that script grants EXECUTE on it).


CREATE OR REPLACE PROCEDURE pr_search_clients (
  p_search   IN  VARCHAR2,
  p_sort_by  IN  VARCHAR2 DEFAULT 'NAME',
  p_result   OUT SYS_REFCURSOR
)
IS
  v_term  VARCHAR2(200);
  v_order VARCHAR2(60);
  v_sql   VARCHAR2(600);
BEGIN
  IF p_search IS NULL OR LENGTH(TRIM(p_search)) < 2 OR LENGTH(p_search) > 50 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'Type between 2 and 50 characters to search.');
  END IF;

  v_order := CASE UPPER(TRIM(p_sort_by))
               WHEN 'NAME'   THEN 'last_name, first_name'
               WHEN 'PHONE'  THEN 'phone'
               WHEN 'NEWEST' THEN 'registered_on DESC, client_id DESC'
               ELSE NULL
             END;
  IF v_order IS NULL THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_input, 'Sort by NAME, PHONE or NEWEST.');
  END IF;

  -- the user's text becomes a pattern that matches itself; wildcards typed by the user lose their special meaning
  v_term := '%' || REPLACE(REPLACE(REPLACE(UPPER(TRIM(p_search)), '\', '\\'), '%', '\%'), '_', '\_') || '%';

  v_sql := 'SELECT client_id, first_name, last_name, phone, email FROM client '
        || 'WHERE UPPER(first_name) LIKE :t1 ESCAPE ''\'' '
        || 'OR UPPER(last_name) LIKE :t2 ESCAPE ''\'' '
        || 'OR phone LIKE :t3 ESCAPE ''\'' '
        || 'ORDER BY ' || v_order;                         -- v_order is one of three fixed texts above

  OPEN p_result FOR v_sql USING v_term, v_term, v_term;    -- values travel as binds, not as SQL text
END pr_search_clients;
/
SHOW ERRORS

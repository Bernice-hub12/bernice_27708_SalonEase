-- ============================================================
-- Script   : phase6_audit_log_queries.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : VI - Advanced Programming and Auditing
-- ============================================================
-- AUDIT LOG QUERIES (Phase VI deliverable: queries/). Run as bernice_admin (or a manager). Each query has its business question.
SET ECHO ON
SET LINESIZE 220
SET PAGESIZE 100
SHOW CON_NAME
COL db_user FORMAT A14
COL table_name FORMAT A16
COL reason FORMAT A75

-- Q1. What happened most recently? (every attempt, allowed or denied, with the user)
SELECT audit_id, db_user, TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS at, table_name, operation, result, rows_affected, reason
FROM audit_log ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY;

-- Q2. How many attempts were allowed and how many denied?
SELECT result, COUNT(*) AS attempts FROM audit_log GROUP BY result ORDER BY result;

-- Q3. Which users try to change data on forbidden days, and how often?
SELECT db_user, COUNT(*) AS denied_attempts, MIN(action_time) AS first_attempt, MAX(action_time) AS last_attempt
FROM audit_log WHERE result = 'DENIED' GROUP BY db_user ORDER BY denied_attempts DESC;

-- Q4. Which tables and operations are attempted most on forbidden days?
SELECT table_name, operation, COUNT(*) AS denied_attempts
FROM audit_log WHERE result = 'DENIED' GROUP BY table_name, operation ORDER BY denied_attempts DESC, table_name;

-- Q5. Why were attempts denied (weekday or holiday)?
SELECT CASE WHEN reason LIKE '%public holiday%' THEN 'HOLIDAY' WHEN reason LIKE '%weekday%' THEN 'WEEKDAY' ELSE 'OTHER' END AS denied_because,
       COUNT(*) AS attempts
FROM audit_log WHERE result = 'DENIED' GROUP BY CASE WHEN reason LIKE '%public holiday%' THEN 'HOLIDAY' WHEN reason LIKE '%weekday%' THEN 'WEEKDAY' ELSE 'OTHER' END;

-- Q6. Activity per day and result (spots unusual spikes)
SELECT TRUNC(action_time) AS day, result, COUNT(*) AS attempts FROM audit_log GROUP BY TRUNC(action_time), result ORDER BY day DESC, result;

-- Q7. How many rows did allowed changes to BOOKING touch? (compound trigger row counts)
SELECT TRUNC(action_time) AS day, operation, COUNT(*) AS statements, SUM(rows_affected) AS rows_changed
FROM audit_log WHERE table_name = 'BOOKING' AND result = 'ALLOWED' GROUP BY TRUNC(action_time), operation ORDER BY day DESC;

-- Q8. Holidays in the upcoming month (the view)
SELECT * FROM vw_upcoming_holidays ORDER BY holiday_date;

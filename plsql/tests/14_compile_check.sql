-- ============================================================
-- Script   : 14_compile_check.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Proves every Phase V object compiled without errors (design question 7).

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COL object_name FORMAT A30
COL text FORMAT A100

-- 1. Every object and its status. Expect PACKAGE 1, PACKAGE BODY 1, FUNCTION 5, PROCEDURE 5, all VALID.
SELECT object_type, object_name, status
FROM user_objects
WHERE object_type IN ('PACKAGE', 'PACKAGE BODY', 'FUNCTION', 'PROCEDURE')
ORDER BY object_type, object_name;

-- 2. Any object that is not VALID. Expect 0.
SELECT COUNT(*) AS invalid_objects
FROM user_objects
WHERE object_type IN ('PACKAGE', 'PACKAGE BODY', 'FUNCTION', 'PROCEDURE')
  AND status <> 'VALID';

-- 3. Compilation errors recorded by Oracle. Expect no rows.
SELECT name, type, line, position, text
FROM user_errors
ORDER BY name, type, sequence;

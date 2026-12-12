-- ============================================================
-- Script   : 05_staging_load.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 7 (checks)


SET ECHO ON

-- Check: counts after the load 
COL check_name FORMAT A40
SELECT 'total rows (expect 1952)'               AS check_name, COUNT(*) AS result FROM stg_hair_salon
UNION ALL
SELECT 'blank book_tod (expect 235)',           COUNT(*) FROM stg_hair_salon WHERE book_tod IS NULL
UNION ALL
SELECT 'no previous visit (expect 949)',        COUNT(*) FROM stg_hair_salon WHERE last_category IS NULL
UNION ALL
SELECT 'no-shows (expect 224)',                 COUNT(*) FROM stg_hair_salon WHERE noshow = '1'
UNION ALL
SELECT 'distinct row_idx (expect 1952)',        COUNT(DISTINCT row_idx) FROM stg_hair_salon;

-- Check: a first look at the loaded rows 
SELECT * FROM stg_hair_salon WHERE row_idx IN ('0', '2', '4', '1951');

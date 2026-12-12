-- ============================================================
-- Script   : 05_staging_create.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 7 (part 1 of 2): create the staging table

SET ECHO ON

CREATE TABLE stg_hair_salon (
  row_idx            VARCHAR2(50),
  book_tod           VARCHAR2(50),
  book_dow           VARCHAR2(50),
  book_category      VARCHAR2(50),
  book_staff         VARCHAR2(50),
  last_category      VARCHAR2(50),
  last_staff         VARCHAR2(50),
  last_day_services  VARCHAR2(50),
  last_receipt_tot   VARCHAR2(50),
  last_dow           VARCHAR2(50),
  last_tod           VARCHAR2(50),
  last_noshow        VARCHAR2(50),
  last_prod_flag     VARCHAR2(50),
  last_cumrev        VARCHAR2(50),
  last_cumbook       VARCHAR2(50),
  last_cumstyle      VARCHAR2(50),
  last_cumcolor      VARCHAR2(50),
  last_cumprod       VARCHAR2(50),
  last_cumcancel     VARCHAR2(50),
  last_cumnoshow     VARCHAR2(50),
  noshow             VARCHAR2(50),
  recency            VARCHAR2(50)
) TABLESPACE salonease_data;

-- Check: the table exists in the data tablespace, is empty, and has 22 text columns (screenshot)
SELECT table_name, tablespace_name FROM user_tables WHERE table_name = 'STG_HAIR_SALON';
SELECT COUNT(*) AS text_columns FROM user_tab_columns
WHERE table_name = 'STG_HAIR_SALON' AND data_type = 'VARCHAR2';
SELECT COUNT(*) AS rows_before_load FROM stg_hair_salon;

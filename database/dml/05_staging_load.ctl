-- ============================================================
-- Script   : 05_staging_load.ctl   (SQL*Loader control file)
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 7 (part 2 of 2): load the raw CSV into STG_HAIR_SALON.
-- Run from a Windows Command Prompt, in the folder that holds this file and the CSV
-- (see the command in 05_staging_load.sql). The CSV itself is never edited.
-- SKIP=1 skips the header row. TRUNCATE empties the table first, so the load can be repeated safely.
-- Empty fields are loaded as NULL.

OPTIONS (SKIP=1)
LOAD DATA
INFILE 'hair_salon_no_show_wrangled_df.csv' "str '\r\n'"
BADFILE '05_staging_load.bad'
TRUNCATE
INTO TABLE stg_hair_salon
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  row_idx            CHAR(50),
  book_tod           CHAR(50),
  book_dow           CHAR(50),
  book_category      CHAR(50),
  book_staff         CHAR(50),
  last_category      CHAR(50),
  last_staff         CHAR(50),
  last_day_services  CHAR(50),
  last_receipt_tot   CHAR(50),
  last_dow           CHAR(50),
  last_tod           CHAR(50),
  last_noshow        CHAR(50),
  last_prod_flag     CHAR(50),
  last_cumrev        CHAR(50),
  last_cumbook       CHAR(50),
  last_cumstyle      CHAR(50),
  last_cumcolor      CHAR(50),
  last_cumprod       CHAR(50),
  last_cumcancel     CHAR(50),
  last_cumnoshow     CHAR(50),
  noshow             CHAR(50),
  recency            CHAR(50)
)

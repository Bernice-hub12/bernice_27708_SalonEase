-- ============================================================
-- Script   : 06_clean.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 8: clean the staged data.
SET ECHO ON
SET SERVEROUTPUT ON

-- Step 0: pre-check. Every number column must convert to NUMBER, otherwise step 5 would fail. Expect 0.
SELECT COUNT(*) AS rows_with_bad_numbers
FROM stg_hair_salon
WHERE VALIDATE_CONVERSION(row_idx            AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_day_services AS NUMBER) = 0
   OR VALIDATE_CONVERSION(last_receipt_tot   AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_noshow       AS NUMBER) = 0
   OR VALIDATE_CONVERSION(last_prod_flag     AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_cumrev       AS NUMBER) = 0
   OR VALIDATE_CONVERSION(last_cumbook       AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_cumstyle     AS NUMBER) = 0
   OR VALIDATE_CONVERSION(last_cumcolor      AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_cumprod      AS NUMBER) = 0
   OR VALIDATE_CONVERSION(last_cumcancel     AS NUMBER) = 0 OR VALIDATE_CONVERSION(last_cumnoshow    AS NUMBER) = 0
   OR VALIDATE_CONVERSION(noshow             AS NUMBER) = 0 OR VALIDATE_CONVERSION(recency           AS NUMBER) = 0;

-- Step 1: trim leading and trailing spaces in every text column.
-- Expected 0 rows: the quality report (dataset card item 15) found no stray spaces. The step proves it.
UPDATE stg_hair_salon SET
  row_idx = TRIM(row_idx), book_tod = TRIM(book_tod), book_dow = TRIM(book_dow),
  book_category = TRIM(book_category), book_staff = TRIM(book_staff),
  last_category = TRIM(last_category), last_staff = TRIM(last_staff),
  last_day_services = TRIM(last_day_services), last_receipt_tot = TRIM(last_receipt_tot),
  last_dow = TRIM(last_dow), last_tod = TRIM(last_tod), last_noshow = TRIM(last_noshow),
  last_prod_flag = TRIM(last_prod_flag), last_cumrev = TRIM(last_cumrev),
  last_cumbook = TRIM(last_cumbook), last_cumstyle = TRIM(last_cumstyle),
  last_cumcolor = TRIM(last_cumcolor), last_cumprod = TRIM(last_cumprod),
  last_cumcancel = TRIM(last_cumcancel), last_cumnoshow = TRIM(last_cumnoshow),
  noshow = TRIM(noshow), recency = TRIM(recency)
WHERE row_idx <> TRIM(row_idx) OR book_tod <> TRIM(book_tod) OR book_dow <> TRIM(book_dow)
   OR book_category <> TRIM(book_category) OR book_staff <> TRIM(book_staff)
   OR last_category <> TRIM(last_category) OR last_staff <> TRIM(last_staff)
   OR last_day_services <> TRIM(last_day_services) OR last_receipt_tot <> TRIM(last_receipt_tot)
   OR last_dow <> TRIM(last_dow) OR last_tod <> TRIM(last_tod) OR last_noshow <> TRIM(last_noshow)
   OR last_prod_flag <> TRIM(last_prod_flag) OR last_cumrev <> TRIM(last_cumrev)
   OR last_cumbook <> TRIM(last_cumbook) OR last_cumstyle <> TRIM(last_cumstyle)
   OR last_cumcolor <> TRIM(last_cumcolor) OR last_cumprod <> TRIM(last_cumprod)
   OR last_cumcancel <> TRIM(last_cumcancel) OR last_cumnoshow <> TRIM(last_cumnoshow)
   OR noshow <> TRIM(noshow) OR recency <> TRIM(recency);
COMMIT;

-- Step 2: one text convention per column, the one the CHECK constraints expect:
-- categories and stylists UPPER CASE, time of day lower case, weekdays Capitalised (Monday).
-- Expected 0 rows: each column is already consistent inside itself (the mixed conventions in dataset
-- card item 13 are between columns, not inside one). There are no spelling variants to merge.
UPDATE stg_hair_salon SET
  book_category = UPPER(book_category), last_category = UPPER(last_category),
  book_staff = UPPER(book_staff),       last_staff = UPPER(last_staff),
  book_tod = LOWER(book_tod),           last_tod = LOWER(last_tod),
  book_dow = INITCAP(book_dow),         last_dow = INITCAP(last_dow)
WHERE book_category <> UPPER(book_category) OR last_category <> UPPER(last_category)
   OR book_staff <> UPPER(book_staff)       OR last_staff <> UPPER(last_staff)
   OR book_tod <> LOWER(book_tod)           OR last_tod <> LOWER(last_tod)
   OR book_dow <> INITCAP(book_dow)         OR last_dow <> INITCAP(last_dow);
COMMIT;

-- Step 3: replace stylist first names by codes (privacy rule from the dataset card). HOUSE stays HOUSE.
-- The order below follows the stylist list in data/README.md. Change it here if Phase II used another order.
-- Expected: 1932 rows for book_staff (1952 - 20 HOUSE), 987 rows for last_staff (1003 - 16 HOUSE).
UPDATE stg_hair_salon SET book_staff = CASE book_staff
  WHEN 'JJ' THEN 'S1' WHEN 'JOANNE' THEN 'S2' WHEN 'KELLY' THEN 'S3'
  WHEN 'BECKY' THEN 'S4' WHEN 'SINEAD' THEN 'S5' WHEN 'TANYA' THEN 'S6' ELSE book_staff END
WHERE book_staff IN ('JJ', 'JOANNE', 'KELLY', 'BECKY', 'SINEAD', 'TANYA');

UPDATE stg_hair_salon SET last_staff = CASE last_staff
  WHEN 'JJ' THEN 'S1' WHEN 'JOANNE' THEN 'S2' WHEN 'KELLY' THEN 'S3'
  WHEN 'BECKY' THEN 'S4' WHEN 'SINEAD' THEN 'S5' WHEN 'TANYA' THEN 'S6' ELSE last_staff END
WHERE last_staff IN ('JJ', 'JOANNE', 'KELLY', 'BECKY', 'SINEAD', 'TANYA');
COMMIT;

-- Step 4: placeholder zeros become NULL (dataset card items 5 and 6).
-- recency = 0 meant "no previous visit", not 0 days. Expected 949 rows.
UPDATE stg_hair_salon SET recency = NULL WHERE TO_NUMBER(recency) = 0;

-- last_receipt_tot = 0 means "no amount recorded". Expected 1201 rows.
UPDATE stg_hair_salon SET last_receipt_tot = NULL WHERE TO_NUMBER(last_receipt_tot) = 0;
COMMIT;
-- last_day_services = 0 is NOT changed: PREVIOUS_VISIT.services_count is NOT NULL DEFAULT 0, so 0 is valid there.

-- Step 5: convert types. Text becomes NUMBER with the sizes from the data dictionary (receipt has decimals).
-- Expected 1952 rows converted into the typed table.
CREATE TABLE stg_hair_salon_clean TABLESPACE salonease_data AS
SELECT CAST(TO_NUMBER(row_idx)           AS NUMBER(4))    AS row_idx,
       CAST(book_tod                     AS VARCHAR2(10)) AS book_tod,
       CAST(book_dow                     AS VARCHAR2(10)) AS book_dow,
       CAST(book_category                AS VARCHAR2(20)) AS book_category,
       CAST(book_staff                   AS VARCHAR2(10)) AS book_staff,
       CAST(last_category                AS VARCHAR2(20)) AS last_category,
       CAST(last_staff                   AS VARCHAR2(10)) AS last_staff,
       CAST(TO_NUMBER(last_day_services) AS NUMBER(2))    AS last_day_services,
       CAST(TO_NUMBER(last_receipt_tot)  AS NUMBER(8,2))  AS last_receipt_tot,
       CAST(last_dow                     AS VARCHAR2(10)) AS last_dow,
       CAST(last_tod                     AS VARCHAR2(10)) AS last_tod,
       CAST(TO_NUMBER(last_noshow)       AS NUMBER(1))    AS last_noshow,
       CAST(TO_NUMBER(last_prod_flag)    AS NUMBER(1))    AS last_prod_flag,
       CAST(TO_NUMBER(last_cumrev)       AS NUMBER(10,2)) AS last_cumrev,
       CAST(TO_NUMBER(last_cumbook)      AS NUMBER(4))    AS last_cumbook,
       CAST(TO_NUMBER(last_cumstyle)     AS NUMBER(4))    AS last_cumstyle,
       CAST(TO_NUMBER(last_cumcolor)     AS NUMBER(4))    AS last_cumcolor,
       CAST(TO_NUMBER(last_cumprod)      AS NUMBER(4))    AS last_cumprod,
       CAST(TO_NUMBER(last_cumcancel)    AS NUMBER(4))    AS last_cumcancel,
       CAST(TO_NUMBER(last_cumnoshow)    AS NUMBER(4))    AS last_cumnoshow,
       CAST(TO_NUMBER(noshow)            AS NUMBER(1))    AS noshow,
       CAST(TO_NUMBER(recency)           AS NUMBER(4))    AS recency
FROM stg_hair_salon;

-- Step 6: duplicates. REPORT ONLY, nothing is deleted. Expected 767 extra rows.
-- Decision (dataset card section 5): these rows are almost all first-time bookings with all-zero history.
-- The file has no client ID and no date, so they cannot be told apart from genuinely separate bookings.
-- Deleting them would remove real bookings and lower the no-show count, so they are kept.
SELECT COUNT(*) AS extra_duplicate_rows
FROM (SELECT ROW_NUMBER() OVER (
              PARTITION BY book_tod, book_dow, book_category, book_staff, last_category, last_staff,
                           last_day_services, last_receipt_tot, last_dow, last_tod, last_noshow,
                           last_prod_flag, last_cumrev, last_cumbook, last_cumstyle, last_cumcolor,
                           last_cumprod, last_cumcancel, last_cumnoshow, noshow, recency
              ORDER BY row_idx) AS rn
      FROM stg_hair_salon_clean)
WHERE rn > 1;

-- Checks (screenshot, PDB name visible)
-- Check 1: row counts. Expect 1952 and 1952.
SELECT (SELECT COUNT(*) FROM stg_hair_salon)       AS staging_rows,
       (SELECT COUNT(*) FROM stg_hair_salon_clean) AS clean_rows
FROM dual;

-- Check 2: no spelling variants left. Expect: 3 categories, 7 stylist codes, 3 time bands, 7 weekdays.
SELECT COUNT(DISTINCT book_category) AS categories, COUNT(DISTINCT book_staff) AS stylist_codes,
       COUNT(DISTINCT book_tod)      AS time_bands, COUNT(DISTINCT book_dow)   AS weekdays
FROM stg_hair_salon_clean;

-- Check 3: stylist codes only (no first names left). Expect S1 to S6 and HOUSE, nothing else.
SELECT book_staff, COUNT(*) AS bookings FROM stg_hair_salon_clean GROUP BY book_staff ORDER BY book_staff;

-- Check 4: NULLs after cleaning. Expect: recency 949, receipt 1201, book_tod 235, last_category 949, last_tod 1094.
SELECT SUM(CASE WHEN recency          IS NULL THEN 1 ELSE 0 END) AS null_recency,
       SUM(CASE WHEN last_receipt_tot IS NULL THEN 1 ELSE 0 END) AS null_receipt,
       SUM(CASE WHEN book_tod         IS NULL THEN 1 ELSE 0 END) AS null_book_tod,
       SUM(CASE WHEN last_category    IS NULL THEN 1 ELSE 0 END) AS null_last_category,
       SUM(CASE WHEN last_tod         IS NULL THEN 1 ELSE 0 END) AS null_last_tod
FROM stg_hair_salon_clean;

-- Check 5: the no-show total survived the cleaning. Expect 224.
SELECT SUM(noshow) AS noshows FROM stg_hair_salon_clean;

-- Check 6: the data types of the clean table (screenshot)
SELECT column_name, data_type, data_length, data_precision, data_scale
FROM user_tab_columns WHERE table_name = 'STG_HAIR_SALON_CLEAN' ORDER BY column_id;

-- ROWS CHANGED PER STEP (fill the "actual" column from the "N rows updated" lines; it should equal "expected")
-- Step                                   expected   actual
-- 1 Trim spaces                                 0
-- 2 Standardise case / merge variants           0
-- 3a Stylist names to codes (book_staff)     1932
-- 3b Stylist names to codes (last_staff)      987
-- 4a recency 0 -> NULL                        949
-- 4b last_receipt_tot 0 -> NULL              1201
-- 5 Convert text to NUMBER (rows copied)     1952
-- 6 Duplicates (kept, not deleted)            767

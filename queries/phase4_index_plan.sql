-- ============================================================
-- Script   : phase4_index_plan.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- Phase IV index proof: the execution plan BEFORE and AFTER the composite index idx_booking_stylist_date (stylist_id, booking_date, start_time).
-- Question answered: "show me one stylist's bookings in a date range, in time order".  Run as bernice_admin in YOUR PDB.
-- Take a screenshot of each of the two plans. Expect: BEFORE = TABLE ACCESS FULL on BOOKING; AFTER = INDEX RANGE SCAN on IDX_BOOKING_STYLIST_DATE.
SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW CON_NAME

-- BEFORE: drop the index (it is rebuilt below)
DROP INDEX idx_booking_stylist_date;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'BOOKING');
EXPLAIN PLAN FOR
SELECT booking_id, booking_date, start_time FROM booking
WHERE stylist_id = 1 AND booking_date BETWEEN DATE '2018-04-01' AND DATE '2018-04-30'
ORDER BY booking_date, start_time;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- AFTER: create the index again
CREATE INDEX idx_booking_stylist_date ON booking (stylist_id, booking_date, start_time) TABLESPACE salonease_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'BOOKING');
EXPLAIN PLAN FOR
SELECT booking_id, booking_date, start_time FROM booking
WHERE stylist_id = 1 AND booking_date BETWEEN DATE '2018-04-01' AND DATE '2018-04-30'
ORDER BY booking_date, start_time;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);
-- NOTE: change the two dates to a month that exists in YOUR booking data (SELECT MIN(booking_date), MAX(booking_date) FROM booking;).
-- With only ~2000 rows Oracle may still choose a full scan; if so, the cost number still shows the difference.

-- ============================================================
-- Script   : 04_views.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 6: views. Run as bernice_admin in YOUR PDB, after 03_indexes.sql.
-- The views are empty until the data is loaded; they are queried again in queries/q4_views.sql.

SET ECHO ON

-- View 1: REPORTING view - one readable row per booking, joining 5 tables.
-- Totals are pre-summed in inline views so a booking with several services or payments is not repeated.
-- WITH READ ONLY: it is for reports, so nobody can change data through it.
CREATE OR REPLACE VIEW vw_booking_details AS
SELECT b.booking_id,
       b.booking_date,
       b.start_time,
       b.status,
       c.first_name || ' ' || c.last_name   AS client_name,
       c.phone                              AS client_phone,
       s.stylist_code,
       NVL(bs.services_count, 0)            AS services_count,
       NVL(bs.services_total, 0)            AS services_total,
       NVL(p.amount_paid, 0)                AS amount_paid
FROM booking b
JOIN client c  ON c.client_id  = b.client_id
JOIN stylist s ON s.stylist_id = b.stylist_id
LEFT JOIN (SELECT booking_id, COUNT(*) AS services_count, SUM(unit_price) AS services_total
           FROM booking_service GROUP BY booking_id) bs ON bs.booking_id = b.booking_id
LEFT JOIN (SELECT booking_id, SUM(amount) AS amount_paid
           FROM payment GROUP BY booking_id) p ON p.booking_id = b.booking_id
WITH READ ONLY;

-- View 2: SUMMARY (GROUP BY) - revenue received per day
CREATE OR REPLACE VIEW vw_daily_revenue AS
SELECT TRUNC(paid_on)             AS pay_date,
       COUNT(*)                   AS payments,
       COUNT(DISTINCT booking_id) AS bookings_paid,
       SUM(amount)                AS revenue
FROM payment
GROUP BY TRUNC(paid_on);

-- View 3: SUMMARY (GROUP BY) - revenue received per month
CREATE OR REPLACE VIEW vw_monthly_revenue AS
SELECT TO_CHAR(paid_on, 'YYYY-MM') AS pay_month,
       COUNT(*)                    AS payments,
       SUM(amount)                 AS revenue
FROM payment
GROUP BY TO_CHAR(paid_on, 'YYYY-MM');

-- View 4: SUMMARY (GROUP BY) - which services are booked most, and what they earn
-- (cancelled bookings are not counted)
CREATE OR REPLACE VIEW vw_service_popularity AS
SELECT sv.service_name,
       sc.category_name,
       COUNT(*)           AS times_booked,
       SUM(bs.unit_price) AS value_booked
FROM booking_service bs
JOIN booking b           ON b.booking_id  = bs.booking_id
JOIN service sv          ON sv.service_id = bs.service_id
JOIN service_category sc ON sc.category_id = sv.category_id
WHERE b.status <> 'CANCELLED'
GROUP BY sv.service_name, sc.category_name;

-- View 5: PROTECTED view WITH CHECK OPTION - only no-show bookings.
-- WITH CHECK OPTION: a row inserted or updated through this view must still satisfy
-- WHERE status = 'NO_SHOW', so nobody can use the view to change a no-show into another status.
-- (View 1 uses WITH READ ONLY instead because it must never be changed at all.)
CREATE OR REPLACE VIEW vw_noshow_bookings AS
SELECT booking_id, client_id, stylist_id, visit_id, booking_date, start_time, status, recency_days
FROM booking
WHERE status = 'NO_SHOW'
WITH CHECK OPTION CONSTRAINT ck_vw_noshow_bookings;

-- Check: the 5 views exist and compile (screenshot)
COL view_name FORMAT A30
SELECT view_name, read_only FROM user_views ORDER BY view_name;
SELECT object_name, status FROM user_objects WHERE object_type = 'VIEW' ORDER BY object_name;

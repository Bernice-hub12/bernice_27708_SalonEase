-- ============================================================
-- Script   : 10_validation.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 10: validate and test. Run as bernice_admin in YOUR PDB, after 07_load_tables.sql.
-- Run the WHOLE file (Run Script, F5) and screenshot each result with the PDB name visible.
-- Every query says what result to expect. A "difference" or "orphans" column must be 0.

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COL check_name FORMAT A55
COL table_name FORMAT A22

-- ------------------------------------------------------------
-- PART 1: row counts, staging versus tables (and why they differ)
-- ------------------------------------------------------------
SELECT check_name, staging_rows, table_rows, staging_rows - table_rows AS difference, reason
FROM (
  SELECT 'BOOKING' AS check_name,
         (SELECT COUNT(*) FROM stg_hair_salon_clean) AS staging_rows,
         (SELECT COUNT(*) FROM booking) AS table_rows,
         'one booking per staged row' AS reason FROM dual
  UNION ALL
  SELECT 'CLIENT_HISTORY', (SELECT COUNT(*) FROM stg_hair_salon_clean), (SELECT COUNT(*) FROM client_history),
         'one totals snapshot per staged row' FROM dual
  UNION ALL
  SELECT 'BOOKING_SERVICE', (SELECT COUNT(*) FROM stg_hair_salon_clean), (SELECT COUNT(*) FROM booking_service),
         'one generated service per booking' FROM dual
  UNION ALL
  SELECT 'PREVIOUS_VISIT', (SELECT COUNT(*) FROM stg_hair_salon_clean WHERE last_category IS NOT NULL),
         (SELECT COUNT(*) FROM previous_visit),
         'only rows that have a previous visit (949 first-time rows have none)' FROM dual
  UNION ALL
  SELECT 'PAYMENT', (SELECT COUNT(*) FROM stg_hair_salon_clean) - (SELECT SUM(noshow) FROM stg_hair_salon_clean)
                    - (SELECT COUNT(*) FROM booking WHERE status = 'CANCELLED'),
         (SELECT COUNT(*) FROM payment),
         'staged rows minus 224 no-shows minus cancelled: only completed bookings are paid' FROM dual
  UNION ALL
  SELECT 'STYLIST', (SELECT COUNT(DISTINCT book_staff) FROM stg_hair_salon_clean), (SELECT COUNT(*) FROM stylist),
         'distinct stylist codes (6 stylists + HOUSE)' FROM dual
  UNION ALL
  SELECT 'SERVICE_CATEGORY', (SELECT COUNT(DISTINCT book_category) FROM stg_hair_salon_clean), (SELECT COUNT(*) FROM service_category),
         'distinct categories' FROM dual
);
-- Not compared with staging (they do not exist in the file): CLIENT (700, generated) and SERVICE (8, price list).
-- Main tables hold 100 or more rows: BOOKING, BOOKING_SERVICE, CLIENT_HISTORY, PREVIOUS_VISIT, PAYMENT, CLIENT.
-- The three small tables (SERVICE_CATEGORY 3, STYLIST 7, SERVICE 8) are lookup tables, small by nature.

-- ------------------------------------------------------------
-- PART 2: no child row without its parent (orphans). Every result must be 0.
-- ------------------------------------------------------------
SELECT 'fk_booking_client' AS check_name, COUNT(*) AS orphans FROM booking b
  WHERE NOT EXISTS (SELECT 1 FROM client c WHERE c.client_id = b.client_id)
UNION ALL
SELECT 'fk_booking_stylist', COUNT(*) FROM booking b
  WHERE NOT EXISTS (SELECT 1 FROM stylist s WHERE s.stylist_id = b.stylist_id)
UNION ALL
SELECT 'fk_booking_previous_visit', COUNT(*) FROM booking b
  WHERE b.visit_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM previous_visit v WHERE v.visit_id = b.visit_id)
UNION ALL
SELECT 'fk_booking_service_booking', COUNT(*) FROM booking_service bs
  WHERE NOT EXISTS (SELECT 1 FROM booking b WHERE b.booking_id = bs.booking_id)
UNION ALL
SELECT 'fk_booking_service_service', COUNT(*) FROM booking_service bs
  WHERE NOT EXISTS (SELECT 1 FROM service s WHERE s.service_id = bs.service_id)
UNION ALL
SELECT 'fk_payment_booking', COUNT(*) FROM payment p
  WHERE NOT EXISTS (SELECT 1 FROM booking b WHERE b.booking_id = p.booking_id)
UNION ALL
SELECT 'fk_service_category', COUNT(*) FROM service s
  WHERE NOT EXISTS (SELECT 1 FROM service_category c WHERE c.category_id = s.category_id)
UNION ALL
SELECT 'fk_previous_visit_stylist', COUNT(*) FROM previous_visit v
  WHERE NOT EXISTS (SELECT 1 FROM stylist s WHERE s.stylist_id = v.stylist_id)
UNION ALL
SELECT 'fk_previous_visit_category', COUNT(*) FROM previous_visit v
  WHERE NOT EXISTS (SELECT 1 FROM service_category c WHERE c.category_id = v.category_id)
UNION ALL
SELECT 'fk_client_history_booking', COUNT(*) FROM client_history h
  WHERE NOT EXISTS (SELECT 1 FROM booking b WHERE b.booking_id = h.booking_id);

-- ------------------------------------------------------------
-- PART 3: constraints are still ENABLED and VALIDATED
-- ------------------------------------------------------------
-- Summary by type (P primary key, R foreign key, U unique, C check or NOT NULL). enabled and validated must equal total.
SELECT constraint_type, COUNT(*) AS total,
       SUM(DECODE(status,    'ENABLED',   1, 0)) AS enabled,
       SUM(DECODE(validated, 'VALIDATED', 1, 0)) AS validated
FROM user_constraints
WHERE table_name IN ('SERVICE_CATEGORY','STYLIST','SERVICE','PREVIOUS_VISIT','CLIENT','BOOKING',
                     'BOOKING_SERVICE','PAYMENT','CLIENT_HISTORY')
GROUP BY constraint_type ORDER BY constraint_type;

-- Any constraint that is not both ENABLED and VALIDATED. Expect no rows.
SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN ('SERVICE_CATEGORY','STYLIST','SERVICE','PREVIOUS_VISIT','CLIENT','BOOKING',
                     'BOOKING_SERVICE','PAYMENT','CLIENT_HISTORY')
  AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

-- ------------------------------------------------------------
-- PART 4: the loaded data agrees with the source and with the business rules. Every result must be 0 unless said.
-- ------------------------------------------------------------
SELECT 'booking weekday differs from the dataset weekday' AS check_name, COUNT(*) AS problems
FROM booking b JOIN stg_hair_salon_clean s ON s.row_idx = b.booking_id
WHERE TO_CHAR(b.booking_date, 'FMDay', 'NLS_DATE_LANGUAGE=ENGLISH') <> s.book_dow
UNION ALL
SELECT 'no-show bookings minus no-shows in the file', 
       (SELECT COUNT(*) FROM booking WHERE status = 'NO_SHOW') - (SELECT SUM(noshow) FROM stg_hair_salon_clean)
FROM dual
UNION ALL
SELECT 'previous visit differs from the file (weekday or receipt)', COUNT(*)
FROM booking b
JOIN previous_visit pv ON pv.visit_id = b.visit_id
JOIN stg_hair_salon_clean s ON s.row_idx = b.booking_id
WHERE pv.day_of_week <> s.last_dow OR NVL(pv.receipt_total, -1) <> NVL(s.last_receipt_tot, -1)
UNION ALL
SELECT 'bookings with no previous visit minus first-time rows (949)',
       (SELECT COUNT(*) FROM booking WHERE visit_id IS NULL) - 949
FROM dual
UNION ALL
SELECT 'client history revenue differs from the file',
       (SELECT SUM(total_revenue) FROM client_history) - (SELECT SUM(last_cumrev) FROM stg_hair_salon_clean)
FROM dual
UNION ALL
SELECT 'payment amount differs from the booking services total', COUNT(*)
FROM payment p
JOIN (SELECT booking_id, SUM(unit_price) AS total FROM booking_service GROUP BY booking_id) t ON t.booking_id = p.booking_id
WHERE p.amount <> t.total
UNION ALL
SELECT 'payments on bookings that are not COMPLETED', COUNT(*)
FROM payment p JOIN booking b ON b.booking_id = p.booking_id
WHERE b.status <> 'COMPLETED'
UNION ALL
SELECT 'two bookings, same stylist, same day, same start time', COUNT(*)
FROM (SELECT stylist_id, booking_date, start_time FROM booking
      GROUP BY stylist_id, booking_date, start_time HAVING COUNT(*) > 1)
UNION ALL
SELECT 'stylist names left in the tables (not S1 to S9 or HOUSE)', COUNT(*)
FROM stylist WHERE NOT REGEXP_LIKE(stylist_code, '^(S[1-9]|HOUSE)$');

-- ------------------------------------------------------------
-- PART 5: joins
-- ------------------------------------------------------------
-- 5.1 Five-table join: who booked what, with which stylist, and what was paid (first 10 bookings by date)
SELECT b.booking_id, b.booking_date, b.start_time, c.first_name || ' ' || c.last_name AS client,
       s.stylist_code, sv.service_name, bs.unit_price, b.status, p.amount AS paid
FROM booking b
JOIN client c           ON c.client_id  = b.client_id
JOIN stylist s          ON s.stylist_id = b.stylist_id
JOIN booking_service bs ON bs.booking_id = b.booking_id
JOIN service sv         ON sv.service_id = bs.service_id
LEFT JOIN payment p     ON p.booking_id = b.booking_id
ORDER BY b.booking_date, b.start_time, b.booking_id
FETCH FIRST 10 ROWS ONLY;

-- 5.2 Outer join: bookings that were NOT paid, by status. Expect 224 NO_SHOW and 29 CANCELLED (253 rows in all).
SELECT b.status, COUNT(*) AS unpaid_bookings
FROM booking b LEFT JOIN payment p ON p.booking_id = b.booking_id
WHERE p.payment_id IS NULL
GROUP BY b.status ORDER BY b.status;

-- ------------------------------------------------------------
-- PART 6: GROUP BY
-- ------------------------------------------------------------
-- 6.1 Bookings and no-shows per stylist, with the no-show rate
SELECT s.stylist_code, COUNT(*) AS bookings,
       SUM(CASE WHEN b.status = 'NO_SHOW' THEN 1 ELSE 0 END) AS no_shows,
       ROUND(100 * SUM(CASE WHEN b.status = 'NO_SHOW' THEN 1 ELSE 0 END) / COUNT(*), 1) AS noshow_pct
FROM booking b JOIN stylist s ON s.stylist_id = b.stylist_id
GROUP BY s.stylist_code ORDER BY bookings DESC;

-- 6.2 Revenue per service category (only paid bookings)
SELECT sc.category_name, COUNT(*) AS paid_services, SUM(bs.unit_price) AS revenue
FROM booking_service bs
JOIN booking b           ON b.booking_id = bs.booking_id
JOIN service sv          ON sv.service_id = bs.service_id
JOIN service_category sc ON sc.category_id = sv.category_id
WHERE b.status = 'COMPLETED'
GROUP BY sc.category_name ORDER BY revenue DESC;

-- 6.3 Payment method share, with HAVING
SELECT method, COUNT(*) AS payments, SUM(amount) AS total
FROM payment GROUP BY method HAVING COUNT(*) > 100 ORDER BY total DESC;

-- ------------------------------------------------------------
-- PART 7: subqueries
-- ------------------------------------------------------------
-- 7.1 Clients with more bookings than the average client. Expect 552 (each client has 2 or 3 bookings; the average is 2.79).
SELECT COUNT(*) AS clients_above_average
FROM (SELECT client_id, COUNT(*) AS n FROM booking GROUP BY client_id)
WHERE n > (SELECT AVG(n) FROM (SELECT COUNT(*) AS n FROM booking GROUP BY client_id));

-- 7.2 Services priced above the average service price
SELECT service_name, price FROM service
WHERE price > (SELECT AVG(price) FROM service) ORDER BY price DESC;

-- 7.3 Correlated subquery: stylists whose no-show rate is above the salon's overall rate
SELECT s.stylist_code,
       ROUND(100 * (SELECT COUNT(*) FROM booking b WHERE b.stylist_id = s.stylist_id AND b.status = 'NO_SHOW')
                 / (SELECT COUNT(*) FROM booking b WHERE b.stylist_id = s.stylist_id), 1) AS noshow_pct
FROM stylist s
WHERE (SELECT COUNT(*) FROM booking b WHERE b.stylist_id = s.stylist_id AND b.status = 'NO_SHOW')
    / (SELECT COUNT(*) FROM booking b WHERE b.stylist_id = s.stylist_id)
    > (SELECT COUNT(CASE WHEN status = 'NO_SHOW' THEN 1 END) / COUNT(*) FROM booking)
ORDER BY noshow_pct DESC;

-- ------------------------------------------------------------
-- PART 8: the views, queried (Task 6 asks for each view's result)
-- ------------------------------------------------------------
-- vw_booking_details has one row per booking. Expect 1952 (proves the pre-summed totals did not repeat rows).
SELECT COUNT(*) AS rows_in_vw_booking_details FROM vw_booking_details;
SELECT * FROM vw_booking_details ORDER BY booking_date, booking_id FETCH FIRST 5 ROWS ONLY;

-- vw_daily_revenue: first 5 days
SELECT * FROM vw_daily_revenue ORDER BY pay_date FETCH FIRST 5 ROWS ONLY;

-- vw_monthly_revenue: expect 5 months, 2018-03 to 2018-07; the revenue column must add up to SUM(payment.amount)
SELECT * FROM vw_monthly_revenue ORDER BY pay_month;
SELECT (SELECT SUM(revenue) FROM vw_monthly_revenue) - (SELECT SUM(amount) FROM payment) AS difference FROM dual;

-- vw_service_popularity: most booked services first (cancelled bookings are not counted)
SELECT * FROM vw_service_popularity ORDER BY times_booked DESC;

-- vw_noshow_bookings: expect 224 rows
SELECT COUNT(*) AS rows_in_vw_noshow_bookings FROM vw_noshow_bookings;

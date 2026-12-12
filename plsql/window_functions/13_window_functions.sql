-- ============================================================
-- Script   : 13_window_functions.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Five window-function analyses on the loaded SalonEase data. Run as bernice_admin in YOUR PDB.
-- Each query has the business question it answers and the decision it supports.


SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100

-- ------------------------------------------------------------
-- Q1 RANK: which stylist earns the most each month?
-- Business question: how do stylists compare on revenue, month by month?
-- Decision: reward the top stylist, and give training or more clients to the one who keeps ranking last.
-- RANK() restarts for every month (PARTITION BY) and gives tied stylists the same rank.
-- ------------------------------------------------------------
SELECT pay_month, stylist_code, revenue,
       RANK() OVER (PARTITION BY pay_month ORDER BY revenue DESC) AS revenue_rank
FROM (SELECT TO_CHAR(p.paid_on, 'YYYY-MM') AS pay_month,
             s.stylist_code,
             SUM(p.amount) AS revenue
        FROM payment p
        JOIN booking b ON b.booking_id = p.booking_id
        JOIN stylist s ON s.stylist_id = b.stylist_id
       GROUP BY TO_CHAR(p.paid_on, 'YYYY-MM'), s.stylist_code)
ORDER BY pay_month, revenue_rank;

-- ------------------------------------------------------------
-- Q2 RUNNING TOTAL: how much has the salon earned so far this month, day by day?
-- Business question: is the month on track, and which days add the most?
-- Decision: compare the running total with the monthly target and plan promotions for slow weeks.
-- SUM() OVER (PARTITION BY month ORDER BY day) is a month-to-date total that restarts every month.
-- ------------------------------------------------------------
SELECT pay_date, revenue,
       SUM(revenue) OVER (PARTITION BY TO_CHAR(pay_date, 'YYYY-MM')
                          ORDER BY pay_date
                          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS month_to_date
FROM vw_daily_revenue
ORDER BY pay_date;

-- ------------------------------------------------------------
-- Q3 LAG: did revenue grow or fall compared with the previous month?
-- Business question: what is the month-over-month change in revenue?
-- Decision: a fall of several percent in a row means act (marketing, reminders); growth shows what works.
-- LAG(revenue) reads the previous month's row; the first month has no previous month, so its change is NULL.
-- ------------------------------------------------------------
SELECT pay_month, revenue,
       LAG(revenue) OVER (ORDER BY pay_month) AS previous_month,
       revenue - LAG(revenue) OVER (ORDER BY pay_month) AS change,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY pay_month))
                 / LAG(revenue) OVER (ORDER BY pay_month), 1) AS change_pct
FROM vw_monthly_revenue
ORDER BY pay_month;

-- ------------------------------------------------------------
-- Q4 ROW_NUMBER: which are the two most popular services in each category?
-- Business question: what should each category promote or stock for?
-- Decision: keep the top services on the price list and bundle them; review the ones that never rank.
-- ROW_NUMBER() numbers the services inside each category (PARTITION BY) from most booked; we keep numbers 1 and 2.
-- ------------------------------------------------------------
SELECT category_name, service_name, times_booked, value_booked, popularity_rank
FROM (SELECT category_name, service_name, times_booked, value_booked,
             ROW_NUMBER() OVER (PARTITION BY category_name ORDER BY times_booked DESC, service_name) AS popularity_rank
        FROM vw_service_popularity)
WHERE popularity_rank <= 2
ORDER BY category_name, popularity_rank;

-- ------------------------------------------------------------
-- Q5 LAG on dates: how many days pass between a client's visits?
-- Business question: how often do clients come back, and who has been away longer than usual?
-- Decision: send a reminder to clients whose gap is far above the average; plan stock and staff around the average.
-- LAG(booking_date) inside each client (PARTITION BY client_id) gives the client's previous booking date.
-- Only paid (COMPLETED) visits are used. First visits have no previous date, so they are left out of the average.
-- ------------------------------------------------------------
SELECT client_id, booking_date, previous_visit, booking_date - previous_visit AS days_between
FROM (SELECT client_id, booking_date,
             LAG(booking_date) OVER (PARTITION BY client_id ORDER BY booking_date, booking_id) AS previous_visit
        FROM booking
       WHERE status = 'COMPLETED')
WHERE previous_visit IS NOT NULL
ORDER BY days_between DESC, client_id
FETCH FIRST 10 ROWS ONLY;

-- Average gap between visits (the figure the 10 longest gaps above are compared with)
SELECT ROUND(AVG(booking_date - previous_visit), 1) AS average_days_between_visits
FROM (SELECT booking_date,
             LAG(booking_date) OVER (PARTITION BY client_id ORDER BY booking_date, booking_id) AS previous_visit
        FROM booking
       WHERE status = 'COMPLETED')
WHERE previous_visit IS NOT NULL;

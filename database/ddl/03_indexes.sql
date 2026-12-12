-- ============================================================
-- Script   : 03_indexes.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 5: indexe
-- Rule: every foreign key column gets an index
-- Already indexed by constraints (in salonease_idx):
--   all primary keys; uq_client_phone, uq_client_email, uq_stylist_stylist_code,
--   uq_service_category_category_name, uq_service_service_name;
--   uq_booking_visit_id (= index of FK fk_booking_previous_visit);
--   uq_client_history_booking_id (= index of FK fk_client_history_booking);
--   pk_booking_service (booking_id, service_id) (= index of FK fk_booking_service_booking).
-- booking.stylist_id is covered by the composite index below (its first column).

SET ECHO ON

-- FK indexes
CREATE INDEX idx_booking_client_id          ON booking (client_id)          TABLESPACE salonease_idx;  -- a client's bookings; delete check on CLIENT
CREATE INDEX idx_booking_service_service_id ON booking_service (service_id) TABLESPACE salonease_idx;  -- which bookings use a service; delete check on SERVICE
CREATE INDEX idx_payment_booking_id         ON payment (booking_id)         TABLESPACE salonease_idx;  -- payments of a booking; delete check on BOOKING
CREATE INDEX idx_service_category_id        ON service (category_id)        TABLESPACE salonease_idx;  -- services of a category
CREATE INDEX idx_previous_visit_stylist_id  ON previous_visit (stylist_id)  TABLESPACE salonease_idx;  -- previous visits per stylist
CREATE INDEX idx_previous_visit_category_id ON previous_visit (category_id) TABLESPACE salonease_idx;  -- previous visits per category

-- Composite index (also serves FK fk_booking_stylist): the stylist's schedule and the double-booking
-- check both filter by stylist, then date, then start time.
CREATE INDEX idx_booking_stylist_date ON booking (stylist_id, booking_date, start_time) TABLESPACE salonease_idx;

-- Frequently used in reports: bookings of one day or one month
CREATE INDEX idx_booking_booking_date ON booking (booking_date) TABLESPACE salonease_idx;

-- Function-based index: case-insensitive search by surname, e.g. WHERE UPPER(last_name) = 'MUKAMANA'
CREATE INDEX idx_client_upper_last_name ON client (UPPER(last_name)) TABLESPACE salonease_idx;

-- Check: every foreign key has an index whose FIRST column is the FK column (screenshot the result)
COL index_name FORMAT A36
COL table_name FORMAT A18
COL tablespace_name FORMAT A16
COL column_name FORMAT A22
SET LINESIZE 200 PAGESIZE 200
SELECT i.index_name, i.index_type, i.uniqueness, i.table_name, i.tablespace_name
FROM user_indexes i
WHERE i.table_name IN ('CLIENT','STYLIST','SERVICE_CATEGORY','SERVICE','PREVIOUS_VISIT',
                       'BOOKING','BOOKING_SERVICE','PAYMENT','CLIENT_HISTORY')
ORDER BY i.table_name, i.index_name;

PROMPT === Foreign keys with NO index starting with the FK column (expect no rows)
SELECT c.table_name, c.constraint_name, cc.column_name
FROM user_constraints c
JOIN user_cons_columns cc ON cc.constraint_name = c.constraint_name AND cc.position = 1
WHERE c.constraint_type = 'R'
  AND NOT EXISTS (SELECT 1 FROM user_ind_columns ic
                  WHERE ic.table_name = c.table_name AND ic.column_name = cc.column_name AND ic.column_position = 1);

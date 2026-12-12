-- ============================================================
-- Script   : 02_constraints.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- TASK 3 (part 2): add every constraint, named and ENABLED + VALIDATED.
-- Prefixes: pk_ primary key, uq_ unique, fk_ foreign key, ck_ check.

SET ECHO ON

-- ---------- PRIMARY KEYS ----------
ALTER TABLE client           ADD CONSTRAINT pk_client           PRIMARY KEY (client_id)   USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE stylist          ADD CONSTRAINT pk_stylist          PRIMARY KEY (stylist_id)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE service_category ADD CONSTRAINT pk_service_category PRIMARY KEY (category_id) USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE service          ADD CONSTRAINT pk_service          PRIMARY KEY (service_id)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE previous_visit   ADD CONSTRAINT pk_previous_visit   PRIMARY KEY (visit_id)    USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE booking          ADD CONSTRAINT pk_booking          PRIMARY KEY (booking_id)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
-- composite key: a service can appear only once in a booking
ALTER TABLE booking_service  ADD CONSTRAINT pk_booking_service  PRIMARY KEY (booking_id, service_id) USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE payment          ADD CONSTRAINT pk_payment          PRIMARY KEY (payment_id)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE client_history   ADD CONSTRAINT pk_client_history   PRIMARY KEY (history_id)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;

-- ---------- UNIQUE ----------
ALTER TABLE client           ADD CONSTRAINT uq_client_phone                  UNIQUE (phone)         USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE client           ADD CONSTRAINT uq_client_email                  UNIQUE (email)         USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE stylist          ADD CONSTRAINT uq_stylist_stylist_code          UNIQUE (stylist_code)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE service_category ADD CONSTRAINT uq_service_category_category_name UNIQUE (category_name) USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
ALTER TABLE service          ADD CONSTRAINT uq_service_service_name          UNIQUE (service_name)  USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
-- a previous visit belongs to at most one booking (1-to-1); NULLs are allowed
ALTER TABLE booking          ADD CONSTRAINT uq_booking_visit_id              UNIQUE (visit_id)      USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;
-- one history snapshot per booking (1-to-1)
ALTER TABLE client_history   ADD CONSTRAINT uq_client_history_booking_id     UNIQUE (booking_id)    USING INDEX TABLESPACE salonease_idx ENABLE VALIDATE;

-- ---------- FOREIGN KEYS (the ON DELETE rule is written on each line) ----------
-- NO ACTION (Oracle default, no clause): history and money records must never be lost
ALTER TABLE service        ADD CONSTRAINT fk_service_category        FOREIGN KEY (category_id) REFERENCES service_category (category_id) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT fk_previous_visit_stylist  FOREIGN KEY (stylist_id)  REFERENCES stylist (stylist_id)           ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT fk_previous_visit_category FOREIGN KEY (category_id) REFERENCES service_category (category_id) ENABLE VALIDATE;
ALTER TABLE booking        ADD CONSTRAINT fk_booking_client          FOREIGN KEY (client_id)   REFERENCES client (client_id)             ENABLE VALIDATE;
ALTER TABLE booking        ADD CONSTRAINT fk_booking_stylist         FOREIGN KEY (stylist_id)  REFERENCES stylist (stylist_id)           ENABLE VALIDATE;
ALTER TABLE booking_service ADD CONSTRAINT fk_booking_service_service FOREIGN KEY (service_id) REFERENCES service (service_id)           ENABLE VALIDATE;
ALTER TABLE payment        ADD CONSTRAINT fk_payment_booking         FOREIGN KEY (booking_id)  REFERENCES booking (booking_id)           ENABLE VALIDATE;
-- ON DELETE SET NULL: the booking stays if its previous-visit record is removed
ALTER TABLE booking        ADD CONSTRAINT fk_booking_previous_visit  FOREIGN KEY (visit_id)    REFERENCES previous_visit (visit_id) ON DELETE SET NULL ENABLE VALIDATE;
-- ON DELETE CASCADE: these rows cannot exist without their booking
ALTER TABLE booking_service ADD CONSTRAINT fk_booking_service_booking FOREIGN KEY (booking_id) REFERENCES booking (booking_id)          ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT fk_client_history_booking  FOREIGN KEY (booking_id)  REFERENCES booking (booking_id)           ON DELETE CASCADE ENABLE VALIDATE;

-- ---------- CHECK ----------
-- client
ALTER TABLE client ADD CONSTRAINT ck_client_phone CHECK (REGEXP_LIKE(phone, '^\+?[0-9]{9,14}$')) ENABLE VALIDATE;
ALTER TABLE client ADD CONSTRAINT ck_client_email CHECK (REGEXP_LIKE(email, '^[^@ ]+@[^@ ]+\.[^@ ]+$')) ENABLE VALIDATE;
-- stylist, category
ALTER TABLE stylist ADD CONSTRAINT ck_stylist_stylist_code CHECK (REGEXP_LIKE(stylist_code, '^(S[1-9]|HOUSE)$')) ENABLE VALIDATE;
ALTER TABLE stylist ADD CONSTRAINT ck_stylist_status       CHECK (status IN ('ACTIVE','INACTIVE')) ENABLE VALIDATE;
ALTER TABLE service_category ADD CONSTRAINT ck_service_category_category_name CHECK (category_name IN ('STYLE','COLOR','MISC')) ENABLE VALIDATE;
-- service
ALTER TABLE service ADD CONSTRAINT ck_service_price        CHECK (price > 0) ENABLE VALIDATE;
ALTER TABLE service ADD CONSTRAINT ck_service_duration_min CHECK (duration_min BETWEEN 5 AND 480) ENABLE VALIDATE;
-- previous_visit
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_services_count CHECK (services_count BETWEEN 0 AND 10) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_receipt_total  CHECK (receipt_total >= 0) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_day_of_week    CHECK (day_of_week IN ('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday')) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_time_of_day    CHECK (time_of_day IN ('morning','afternoon','evening')) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_noshow_flag    CHECK (noshow_flag IN (0,1)) ENABLE VALIDATE;
ALTER TABLE previous_visit ADD CONSTRAINT ck_previous_visit_product_flag   CHECK (product_flag IN (0,1)) ENABLE VALIDATE;
-- booking
ALTER TABLE booking ADD CONSTRAINT ck_booking_start_time   CHECK (REGEXP_LIKE(start_time, '^([01][0-9]|2[0-3]):[0-5][0-9]$')) ENABLE VALIDATE;
ALTER TABLE booking ADD CONSTRAINT ck_booking_status       CHECK (status IN ('BOOKED','COMPLETED','CANCELLED','NO_SHOW')) ENABLE VALIDATE;
ALTER TABLE booking ADD CONSTRAINT ck_booking_recency_days CHECK (recency_days > 0) ENABLE VALIDATE;
-- booking_service, payment
ALTER TABLE booking_service ADD CONSTRAINT ck_booking_service_unit_price CHECK (unit_price > 0) ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT ck_payment_amount CHECK (amount > 0) ENABLE VALIDATE;
ALTER TABLE payment ADD CONSTRAINT ck_payment_method CHECK (method IN ('CASH','MOBILE_MONEY','CARD')) ENABLE VALIDATE;
-- client_history
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_revenue       CHECK (total_revenue >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_bookings      CHECK (total_bookings >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_style         CHECK (total_style >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_color         CHECK (total_color >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_product       CHECK (total_product >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_cancellations CHECK (total_cancellations >= 0) ENABLE VALIDATE;
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_total_noshows       CHECK (total_noshows >= 0) ENABLE VALIDATE;
-- project rule: style + color services cannot exceed total bookings (the rest are MISC)
ALTER TABLE client_history ADD CONSTRAINT ck_client_history_service_mix CHECK (total_bookings >= total_style + total_color) ENABLE VALIDATE;

-- Status of every constraint of the 9 tables
COL constraint_name FORMAT A40
COL table_name FORMAT A18
SET LINESIZE 200 PAGESIZE 200
SELECT constraint_name, constraint_type AS typ, table_name, status, validated, delete_rule
FROM user_constraints
WHERE table_name IN ('CLIENT','STYLIST','SERVICE_CATEGORY','SERVICE','PREVIOUS_VISIT',
                     'BOOKING','BOOKING_SERVICE','PAYMENT','CLIENT_HISTORY')
ORDER BY table_name, constraint_type, constraint_name;

-- Must be 0 (all ENABLED and VALIDATED)
SELECT COUNT(*) AS not_enabled_or_validated
FROM user_constraints
WHERE table_name IN ('CLIENT','STYLIST','SERVICE_CATEGORY','SERVICE','PREVIOUS_VISIT',
                     'BOOKING','BOOKING_SERVICE','PAYMENT','CLIENT_HISTORY')
  AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

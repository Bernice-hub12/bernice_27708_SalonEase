-- ============================================================
-- Script   : 01_salonease_pkg_spec.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Package SPECIFICATION: the settings, error numbers and named exceptions every other object uses,
-- plus the public report and maintenance subprograms (their bodies are in 12_salonease_pkg_body.sql).


CREATE OR REPLACE PACKAGE salonease_pkg AS

  -- Business settings: change a value HERE, not inside the subprograms.
  gc_open_minute      CONSTANT PLS_INTEGER := 480;    -- salon opens 08:00 (minutes after midnight)
  gc_close_minute     CONSTANT PLS_INTEGER := 1200;   -- salon closes 20:00
  gc_payment_methods  CONSTANT VARCHAR2(60) := ',CASH,MOBILE_MONEY,CARD,';  -- same list as ck_payment_method

  -- Status words (same as ck_booking_status and ck_stylist_status). %TYPE follows the column.
  gc_status_booked     CONSTANT booking.status%TYPE := 'BOOKED';
  gc_status_completed  CONSTANT booking.status%TYPE := 'COMPLETED';
  gc_status_cancelled  CONSTANT booking.status%TYPE := 'CANCELLED';
  gc_status_no_show    CONSTANT booking.status%TYPE := 'NO_SHOW';
  gc_stylist_active    CONSTANT stylist.status%TYPE := 'ACTIVE';

  -- Application error numbers (Oracle allows -20000 to -20999)
  gc_err_unavailable    CONSTANT PLS_INTEGER := -20001;  -- stylist already booked at that time
  gc_err_invalid_time   CONSTANT PLS_INTEGER := -20002;  -- bad time format, in the past, or outside opening hours
  gc_err_not_found      CONSTANT PLS_INTEGER := -20003;  -- booking, client, stylist or service does not exist
  gc_err_invalid_status CONSTANT PLS_INTEGER := -20004;  -- action not allowed for the booking's status
  gc_err_duplicate      CONSTANT PLS_INTEGER := -20005;  -- phone/email already registered, service listed twice
  gc_err_invalid_payment CONSTANT PLS_INTEGER := -20006; -- amount is zero, negative, above the balance, or already paid
  gc_err_stylist_inactive CONSTANT PLS_INTEGER := -20007;
  gc_err_invalid_input  CONSTANT PLS_INTEGER := -20008;  -- missing or badly formed input

  -- Named exceptions, so a caller can write WHEN salonease_pkg.ex_stylist_unavailable THEN ...
  ex_stylist_unavailable  EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_stylist_unavailable, -20001);
  ex_invalid_time         EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_invalid_time,        -20002);
  ex_not_found            EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_not_found,           -20003);
  ex_invalid_status       EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_invalid_status,      -20004);
  ex_duplicate            EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_duplicate,           -20005);
  ex_invalid_payment      EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_invalid_payment,     -20006);
  ex_stylist_inactive     EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_stylist_inactive,    -20007);
  ex_invalid_input        EXCEPTION;  PRAGMA EXCEPTION_INIT(ex_invalid_input,       -20008);

  -- Revenue received in one month, p_year_month written YYYY-MM (for the dashboard).
  FUNCTION fn_month_revenue (p_year_month IN VARCHAR2) RETURN NUMBER;

  -- End-of-day job: every BOOKED appointment dated before p_up_to becomes NO_SHOW.
  -- p_closed returns how many appointments were changed. The caller commits.
  PROCEDURE pr_close_past_bookings (p_up_to IN DATE, p_closed OUT PLS_INTEGER);

  -- Prints daily revenue between two dates (DBMS_OUTPUT), with a total line.
  PROCEDURE pr_print_daily_revenue (p_from IN DATE, p_to IN DATE);

END salonease_pkg;
/
SHOW ERRORS

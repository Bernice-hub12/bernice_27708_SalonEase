-- ============================================================
-- Script   : 02_fn_time_to_min.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Function (helper / validation): turns 'HH:MI' text into minutes after midnight, e.g. '09:30' -> 570.
-- The booking table stores start_time as text, so every time rule first converts it with this function.
-- Called from: fn_is_valid_booking_time, fn_is_stylist_available, pr_book_appointment.


CREATE OR REPLACE FUNCTION fn_time_to_min (
  p_time IN booking.start_time%TYPE
) RETURN PLS_INTEGER DETERMINISTIC
IS
  v_hour   PLS_INTEGER;
  v_minute PLS_INTEGER;
BEGIN
  IF p_time IS NULL OR NOT REGEXP_LIKE(p_time, '^[0-9]{2}:[0-9]{2}$') THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_time,
      'Start time "' || p_time || '" is not valid. Write it as HH:MI, for example 09:30.');
  END IF;

  v_hour   := TO_NUMBER(SUBSTR(p_time, 1, 2));
  v_minute := TO_NUMBER(SUBSTR(p_time, 4, 2));

  IF v_hour > 23 OR v_minute > 59 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_time,
      'Start time "' || p_time || '" is not a real time of day (hours 00-23, minutes 00-59).');
  END IF;

  RETURN v_hour * 60 + v_minute;
END fn_time_to_min;
/
SHOW ERRORS

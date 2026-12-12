-- ============================================================
-- Script   : 03_fn_is_valid_booking_time.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Function (validation): 'Y' if an appointment of p_duration_min minutes starting at p_start_time on p_date
-- is in the future AND finishes inside opening hours (08:00-20:00, set in salonease_pkg); otherwise 'N'.
-- Returns Y/N text (not BOOLEAN) so it can also be used inside SQL and in APEX validations.
-- Called from: pr_book_appointment and the APEX booking page.


CREATE OR REPLACE FUNCTION fn_is_valid_booking_time (
  p_date         IN DATE,
  p_start_time   IN booking.start_time%TYPE,
  p_duration_min IN service.duration_min%TYPE
) RETURN VARCHAR2
IS
  v_start PLS_INTEGER;
BEGIN
  IF p_date IS NULL OR p_duration_min IS NULL THEN
    RETURN 'N';
  END IF;

  v_start := fn_time_to_min(p_start_time);          -- bad format raises -20002, handled below

  IF v_start < salonease_pkg.gc_open_minute
     OR v_start + p_duration_min > salonease_pkg.gc_close_minute THEN
    RETURN 'N';                                      -- outside opening hours
  END IF;

  IF TRUNC(p_date) + v_start / 1440 < SYSDATE THEN
    RETURN 'N';                                      -- in the past
  END IF;

  RETURN 'Y';
EXCEPTION
  WHEN salonease_pkg.ex_invalid_time THEN
    RETURN 'N';                                      -- an unreadable time is simply not valid
END fn_is_valid_booking_time;
/
SHOW ERRORS

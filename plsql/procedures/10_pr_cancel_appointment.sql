-- ============================================================
-- Script   : 10_pr_cancel_appointment.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Procedure: cancel an appointment (BOOKED -> CANCELLED). Parameters: 1 IN, 1 OUT (the status it had before).
-- Rules: only a BOOKED appointment can be cancelled, and only from today onward. A BOOKED appointment whose
-- date has passed is handled by the end-of-day job (salonease_pkg.pr_close_past_bookings), not cancelled.
-- A cancelled appointment frees the stylist's time slot (fn_is_stylist_available ignores CANCELLED).
-- The procedure does not COMMIT: the calling program decides.


CREATE OR REPLACE PROCEDURE pr_cancel_appointment (
  p_booking_id      IN  booking.booking_id%TYPE,
  p_previous_status OUT booking.status%TYPE
)
IS
  v_date booking.booking_date%TYPE;
BEGIN
  p_previous_status := NULL;

  SELECT status, booking_date
    INTO p_previous_status, v_date
    FROM booking
   WHERE booking_id = p_booking_id
     FOR UPDATE;

  IF p_previous_status <> salonease_pkg.gc_status_booked THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_status,
      'Only a BOOKED appointment can be cancelled. Booking ' || p_booking_id || ' is ' || p_previous_status || '.');
  END IF;

  IF v_date < TRUNC(SYSDATE) THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_status,
      'Booking ' || p_booking_id || ' is in the past and cannot be cancelled. It is closed as NO_SHOW by the end-of-day job.');
  END IF;

  UPDATE booking
     SET status = salonease_pkg.gc_status_cancelled
   WHERE booking_id = p_booking_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    p_previous_status := NULL;
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found, 'Booking ' || p_booking_id || ' does not exist.');
END pr_cancel_appointment;
/
SHOW ERRORS

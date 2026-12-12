-- ============================================================
-- Script   : 09_pr_complete_appointment.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Procedure: mark an appointment as done (BOOKED -> COMPLETED). Parameters: 1 IN.
-- Rules: only a BOOKED appointment can be completed, and not before its date (today is allowed).
-- The row is locked (FOR UPDATE) so two receptionists cannot change it at the same moment.
-- The procedure does not COMMIT: the calling program decides.


CREATE OR REPLACE PROCEDURE pr_complete_appointment (
  p_booking_id IN booking.booking_id%TYPE
)
IS
  v_status booking.status%TYPE;
  v_date   booking.booking_date%TYPE;
BEGIN
  SELECT status, booking_date
    INTO v_status, v_date
    FROM booking
   WHERE booking_id = p_booking_id
     FOR UPDATE;

  IF v_status <> salonease_pkg.gc_status_booked THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_status,
      'Only a BOOKED appointment can be completed. Booking ' || p_booking_id || ' is ' || v_status || '.');
  END IF;

  IF v_date > TRUNC(SYSDATE) THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_invalid_status,
      'Booking ' || p_booking_id || ' is on ' || TO_CHAR(v_date, 'YYYY-MM-DD') || ' and cannot be completed before that day.');
  END IF;

  UPDATE booking
     SET status = salonease_pkg.gc_status_completed
   WHERE booking_id = p_booking_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found, 'Booking ' || p_booking_id || ' does not exist.');
END pr_complete_appointment;
/
SHOW ERRORS

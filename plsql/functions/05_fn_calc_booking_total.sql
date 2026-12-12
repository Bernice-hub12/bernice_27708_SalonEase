-- ============================================================
-- Script   : 05_fn_calc_booking_total.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Function (calculation): total price of all services in one booking = SUM(unit_price).
-- unit_price (not the current service price) is used, so old totals never change when the price list changes.
-- Called from: pr_record_payment (balance), views/reports and the APEX appointment page.


CREATE OR REPLACE FUNCTION fn_calc_booking_total (
  p_booking_id IN booking.booking_id%TYPE
) RETURN NUMBER
IS
  v_exists PLS_INTEGER;
  v_total  NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_exists FROM booking WHERE booking_id = p_booking_id;
  IF v_exists = 0 THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found,
      'Booking ' || p_booking_id || ' does not exist.');
  END IF;

  SELECT NVL(SUM(unit_price), 0)
    INTO v_total
    FROM booking_service
   WHERE booking_id = p_booking_id;

  RETURN v_total;
END fn_calc_booking_total;
/
SHOW ERRORS

-- ============================================================
-- Script   : 06_fn_get_service_price.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : V - PL/SQL Development
-- ============================================================
-- Function (lookup): current price of one service from the price list.
-- Called from: pr_book_appointment (price copied into booking_service.unit_price) and the APEX booking form
-- (shows the price when the receptionist picks a service).


CREATE OR REPLACE FUNCTION fn_get_service_price (
  p_service_id IN service.service_id%TYPE
) RETURN service.price%TYPE
IS
  v_price service.price%TYPE;
BEGIN
  SELECT price INTO v_price FROM service WHERE service_id = p_service_id;
  RETURN v_price;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(salonease_pkg.gc_err_not_found,
      'Service ' || p_service_id || ' does not exist in the price list.');
END fn_get_service_price;
/
SHOW ERRORS

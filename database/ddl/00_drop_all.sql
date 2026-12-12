-- ============================================================
-- Script   : 00_drop_all.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : IV - Tables, Data Loading and Validation
-- ============================================================
-- OPTIONAL: wipes the Phase IV objects so you can start again. Run as bernice_admin in your PDB.
-- (Phase III objects - PDB, user, tablespaces - are NOT touched.)
-- Errors such as ORA-00942 (table does not exist) are harmless here.
DROP VIEW vw_booking_details;
DROP VIEW vw_daily_revenue;
DROP VIEW vw_service_popularity;
DROP VIEW vw_noshow_bookings;
DROP TABLE payment          PURGE;
DROP TABLE booking_service  PURGE;
DROP TABLE client_history   PURGE;
DROP TABLE booking          PURGE;
DROP TABLE previous_visit   PURGE;
DROP TABLE service          PURGE;
DROP TABLE client           PURGE;
DROP TABLE stylist          PURGE;
DROP TABLE service_category PURGE;
DROP TABLE stg_salon_raw    PURGE;
DROP TABLE clean_log        PURGE;

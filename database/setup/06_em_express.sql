-- ============================================================
-- Script   : 06_em_express.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: bernice_admin (or SYSDBA) INSIDE your PDB.
-- Student ID 27708 -> last two digits 08 -> HTTPS port 5508.
-- (If your database is a different student ID, change the port to 55 + last two digits.)

ALTER SESSION SET CONTAINER = wed_27708_bernice_salonease_db;
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5508);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT FROM dual;

-- Then open  https://localhost:5508/em  in your browser,
-- log in as bernice_admin / bernice (leave Container blank).
-- Screenshots: PDB name, username, and the Storage > Tablespaces page.
-- If EM Express is not in your Oracle version (21c+ removed it), use SQL Developer:
--   View > DBA > add connection > Storage > Tablespaces, and screenshot that instead.

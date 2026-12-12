-- ============================================================
-- Script   : 01_create_pdb.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: SYSDBA connected to the CONTAINER (CDB$ROOT).
--   sqlplus / as sysdba
-- PDB name rule: lowercase letters, digits, underscore; starts with a letter; max 30 chars.
-- Pattern: <group>_<studentID>_<firstname>_<project>_db
--   wed_27708_bernice_salonease_db = 30 characters.



SET ECHO ON
SET LINESIZE 200
SHOW CON_NAME


SHOW PARAMETER db_create_file_dest
SELECT name FROM v$datafile WHERE con_id = 2 AND ROWNUM <= 1;  -- shows the seed folder


CREATE PLUGGABLE DATABASE wed_27708_bernice_salonease_db
  ADMIN USER bernice_admin IDENTIFIED BY bernice
  FILE_NAME_CONVERT = ('C:\USERS\LAPTOP\DESKTOP\ORADATA\ORCL\PDBSEED\',
                       'C:\USERS\LAPTOP\DESKTOP\ORADATA\ORCL\WED_27708_BERNICE_SALONEASE_DB\');


ALTER PLUGGABLE DATABASE wed_27708_bernice_salonease_db OPEN;
ALTER PLUGGABLE DATABASE wed_27708_bernice_salonease_db SAVE STATE;

SELECT name, open_mode FROM v$pdbs;

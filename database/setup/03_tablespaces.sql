-- ============================================================
-- Script   : 03_tablespaces.sql
-- Student  : IGIRANEZA Bernice Gentille   ID: 27708
-- Group    : C (Wednesday)
-- Project  : SalonEase: Salon Appointment and Management System
-- Phase    : III - Database (PDB) Creation
-- ============================================================
-- Run as: bernice_admin (or SYSDBA) INSIDE your PDB.
--   sqlplus bernice_admin/bernice@localhost:1521/wed_27708_bernice_salonease_db
-- Project word used in tablespace names: salonease

SET ECHO ON
SHOW CON_NAME

-- Folder for the datafiles. Type it when asked, ending with a slash, e.g.
--   Linux  : /opt/oracle/oradata/XE/wed_27708_bernice_salonease_db/
--   Windows: C:\app\oradata\ORCL\wed_27708_bernice_salonease_db\
-- If Oracle Managed Files is on, you may delete the 'file name' part and write only SIZE ...
ACCEPT df_dir CHAR PROMPT 'Datafile folder (ending with / or \): '

CREATE TABLESPACE salonease_data
  DATAFILE '&df_dir.salonease_data01.dbf' SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE salonease_idx
  DATAFILE '&df_dir.salonease_idx01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE salonease_temp
  TEMPFILE '&df_dir.salonease_temp01.dbf' SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Defaults and quotas for the admin user
ALTER USER bernice_admin
  DEFAULT TABLESPACE salonease_data
  TEMPORARY TABLESPACE salonease_temp
  QUOTA UNLIMITED ON salonease_data
  QUOTA UNLIMITED ON salonease_idx;

-- 01_admin_users.sql
-- Run as SYSDBA. Creates the three lab users inside the XEPDB1 pluggable database.
-- Passwords come from the substitution variables below (defaults are lab-only).

DEFINE manager_pw = 'Manager#123'
DEFINE user1_pw   = 'User1#123'
DEFINE user2_pw   = 'User2#123'

WHENEVER SQLERROR EXIT FAILURE
ALTER SESSION SET CONTAINER = XEPDB1;
SHOW CON_NAME;
WHENEVER SQLERROR CONTINUE

-- Re-runnable cleanup. Close any open sessions of these users first (ORA-01940 otherwise).
BEGIN
  FOR u IN (SELECT username FROM dba_users WHERE username IN ('MANAGER','USER1','USER2')) LOOP
    EXECUTE IMMEDIATE 'DROP USER ' || u.username || ' CASCADE';
  END LOOP;
END;
/

CREATE USER MANAGER IDENTIFIED BY "&manager_pw" QUOTA UNLIMITED ON USERS;
CREATE USER USER1   IDENTIFIED BY "&user1_pw"   QUOTA UNLIMITED ON USERS;
CREATE USER USER2   IDENTIFIED BY "&user2_pw"   QUOTA UNLIMITED ON USERS;

GRANT CREATE SESSION TO MANAGER, USER1, USER2;

-- MANAGER: user administration only (lab). No schema objects, no GRANT ANY PRIVILEGE.
GRANT CREATE USER, ALTER USER, DROP USER TO MANAGER;

-- USER1: schema owner.
GRANT CREATE TABLE, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO USER1;

-- USER1 may read the locking views for the bonus lab (read-only).
GRANT SELECT ON sys.v_$session TO USER1;

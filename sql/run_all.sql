-- run_all.sql
-- Runs the whole project in the right order. Start it from the sql/ folder:
--   cd sql
--   sqlplus / as sysdba @run_all.sql
-- Passwords are the DEFINEs in 01_admin_users.sql. Change them there.

SET ECHO OFF
SET TERMOUT ON
WHENEVER SQLERROR CONTINUE

@@01_admin_users.sql

CONNECT USER1/"&user1_pw"@localhost:1521/XEPDB1
@@02_schema.sql
@@03_functions.sql
@@04_triggers.sql
@@05_procedures.sql
@@06_grants.sql
@@07_seed_data.sql
@@09_tests.sql

CONNECT USER2/"&user2_pw"@localhost:1521/XEPDB1
@@08_demo.sql

EXIT

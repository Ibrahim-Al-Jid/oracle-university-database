-- 09_tests.sql
-- Run as USER1. Self-checking tests: prints PASS/FAIL per check and a summary.
-- Resets the data first (runs 07_seed_data.sql), so run it on a lab database only.

@@07_seed_data.sql

SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK OFF

DECLARE
  v_pass NUMBER := 0;
  v_fail NUMBER := 0;
  v_n    NUMBER;
  v_s    VARCHAR2(50);

  PROCEDURE check_that(p_name VARCHAR2, p_ok BOOLEAN) IS
  BEGIN
    IF p_ok THEN v_pass := v_pass + 1; DBMS_OUTPUT.PUT_LINE('PASS  ' || p_name);
    ELSE         v_fail := v_fail + 1; DBMS_OUTPUT.PUT_LINE('FAIL  ' || p_name);
    END IF;
  END;

  -- Runs a statement and returns the Oracle error code it raised (0 if none).
  FUNCTION err_of(p_sql VARCHAR2) RETURN NUMBER IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
    RETURN 0;
  EXCEPTION WHEN OTHERS THEN
    RETURN SQLCODE;
  END;
BEGIN
  -- Grade boundaries (including the decimal scores the old version turned into F)
  check_that('grade 100 = A',   FN_CALC_GRADE(100)   = 'A');
  check_that('grade 90 = A',    FN_CALC_GRADE(90)    = 'A');
  check_that('grade 89.5 = B',  FN_CALC_GRADE(89.5)  = 'B');
  check_that('grade 80 = B',    FN_CALC_GRADE(80)    = 'B');
  check_that('grade 79.9 = C',  FN_CALC_GRADE(79.9)  = 'C');
  check_that('grade 60 = D',    FN_CALC_GRADE(60)    = 'D');
  check_that('grade 59.99 = F', FN_CALC_GRADE(59.99) = 'F');
  check_that('grade 0 = F',     FN_CALC_GRADE(0)     = 'F');

  -- Result trigger: grade, status, credits
  INSERT INTO examresults (id, registration_id, score) VALUES (1, 1, 85);
  SELECT grade INTO v_s FROM examresults WHERE id = 1;
  check_that('trigger sets grade B for 85', v_s = 'B');
  SELECT status INTO v_s FROM examresults WHERE id = 1;
  check_that('trigger sets status Pass', v_s = 'Pass');
  SELECT total_credits INTO v_n FROM students WHERE id = 1;
  check_that('passing adds 3 credits', v_n = 3);

  UPDATE examresults SET score = 50 WHERE id = 1;
  SELECT status INTO v_s FROM examresults WHERE id = 1;
  check_that('changing score to 50 gives Fail', v_s = 'Fail');
  SELECT total_credits INTO v_n FROM students WHERE id = 1;
  check_that('losing the pass removes the credits', v_n = 0);
  UPDATE examresults SET score = 95 WHERE id = 1;
  SELECT total_credits INTO v_n FROM students WHERE id = 1;
  check_that('passing again restores credits', v_n = 3);

  -- Constraints
  check_that('one result per registration (ORA-00001)',
             err_of('INSERT INTO examresults (id, registration_id, score) VALUES (2, 1, 70)') = -1);
  check_that('score above 100 rejected (ORA-02290)',
             err_of('INSERT INTO examresults (id, registration_id, score) VALUES (3, 2, 101)') = -2290);
  check_that('duplicate registration rejected (ORA-00001)',
             err_of('INSERT INTO register (id, student_id, course_id) VALUES (50, 1, 101)') = -1);

  -- Prerequisite rule
  SELECT COUNT(*) INTO v_n FROM audittrail;
  check_that('prerequisite blocks student 4 (ORA-20001)',
             err_of('INSERT INTO register (id, student_id, course_id) VALUES (51, 4, 102)') = -20001);
  DECLARE v_after NUMBER; BEGIN
    SELECT COUNT(*) INTO v_after FROM audittrail;
    check_that('blocked registration is not audited', v_after = v_n);
  END;
  check_that('student 1 may register for Adv Databases',
             err_of('INSERT INTO register (id, student_id, course_id) VALUES (52, 1, 102)') = 0);
  check_that('unknown course gives a clear error (ORA-20002)',
             err_of('INSERT INTO register (id, student_id, course_id) VALUES (53, 1, 999)') = -20002);

  -- Audit
  SELECT COUNT(*) INTO v_n FROM audittrail WHERE operation = 'INSERT' AND new_data LIKE 'id=52;%';
  check_that('registration insert is audited', v_n = 1);
  DELETE FROM register WHERE id = 52;
  SELECT COUNT(*) INTO v_n FROM audittrail WHERE operation = 'DELETE' AND old_data LIKE 'id=52;%';
  check_that('registration delete is audited', v_n = 1);

  -- GPA
  check_that('GPA of student 1 is 4 (one A)', FN_CALC_GPA(1) = 4);
  check_that('GPA is NULL without results',   FN_CALC_GPA(5) IS NULL);

  -- Warnings and suspension for student 3 (four failed courses)
  INSERT INTO register (id, student_id, course_id) VALUES (60, 3, 104);
  INSERT INTO register (id, student_id, course_id) VALUES (61, 3, 105);
  INSERT INTO register (id, student_id, course_id) VALUES (62, 3, 101);
  INSERT INTO examresults (id, registration_id, score) VALUES (10, 3, 40);
  INSERT INTO examresults (id, registration_id, score) VALUES (11, 60, 30);
  PR_ISSUE_WARNINGS; PR_ISSUE_WARNINGS;
  SELECT COUNT(*) INTO v_n FROM warnings WHERE student_id = 3;
  check_that('2 failures: one warning, and re-running adds none', v_n = 1);
  INSERT INTO examresults (id, registration_id, score) VALUES (12, 61, 20);
  INSERT INTO examresults (id, registration_id, score) VALUES (13, 62, 10);
  PR_ISSUE_WARNINGS;
  SELECT COUNT(*) INTO v_n FROM warnings WHERE student_id = 3;
  check_that('4 failures: three warnings in total', v_n = 3);
  SELECT COUNT(*) INTO v_n FROM audittrail WHERE table_name = 'STUDENTS';
  PR_SUSPEND_STUDENTS; PR_SUSPEND_STUDENTS;
  SELECT academic_status INTO v_s FROM students WHERE id = 3;
  check_that('student 3 is suspended', v_s = 'Suspended');
  DECLARE v_after NUMBER; BEGIN
    SELECT COUNT(*) INTO v_after FROM audittrail WHERE table_name = 'STUDENTS';
    check_that('suspension audited exactly once', v_after = v_n + 1);
  END;
  check_that('suspended student cannot register (ORA-20003)',
             err_of('INSERT INTO register (id, student_id, course_id) VALUES (63, 3, 102)') = -20003);

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('------------------------------');
  DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass || '   Failed: ' || v_fail);
END;
/

@@07_seed_data.sql

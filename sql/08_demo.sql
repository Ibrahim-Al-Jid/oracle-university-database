-- 08_demo.sql
-- Run as USER2 (the application user). Needs 07_seed_data.sql first.
-- Walks through every feature. Expected output is in results/demo_output.txt.

SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 140
SET PAGESIZE 50

PROMPT == 1. Record a result: grade and status are computed from the score
INSERT INTO USER1.EXAMRESULTS (id, registration_id, score) VALUES (1, 1, 85);
INSERT INTO USER1.EXAMS (id, course_id, exam_date, exam_type) VALUES (1, 101, DATE '2026-12-20', 'Midterm');
INSERT INTO USER1.EXAMS (id, course_id, exam_date, exam_type) VALUES (2, 101, DATE '2027-01-10', 'Final');
COMMIT;
SELECT id, registration_id, score, grade, status FROM USER1.EXAMRESULTS;
SELECT id, name, total_credits FROM USER1.STUDENTS WHERE id = 1;

PROMPT == 2. Prerequisite rule: Ibrahim (4) has not passed Databases, so Adv Databases is blocked
BEGIN
  INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (20, 4, 102);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: registration was allowed');
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Blocked as expected: ' || SQLERRM);
END;
/

PROMPT == 3. Omnya (1) passed Databases, so Adv Databases is allowed
INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (21, 1, 102);
COMMIT;
SELECT id, student_id, course_id FROM USER1.REGISTER WHERE student_id = 1 ORDER BY id;

PROMPT == 4. Course report for Databases (101)
BEGIN USER1.PR_COURSE_PERFORMANCE_REPORT(101); END;
/

PROMPT == 5. GPA (SELECT-callable function)
SELECT USER1.FN_CALC_GPA(1) AS gpa_omnya FROM dual;

PROMPT == 6. Mohamed (3) fails two courses: he gets a warning. Running it again adds nothing.
INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (6, 3, 104);
INSERT INTO USER1.EXAMRESULTS (id, registration_id, score) VALUES (30, 3, 40);
INSERT INTO USER1.EXAMRESULTS (id, registration_id, score) VALUES (31, 6, 50);
COMMIT;
EXEC USER1.PR_ISSUE_WARNINGS;
EXEC USER1.PR_ISSUE_WARNINGS;
SELECT student_id, warning_reason, fail_count FROM USER1.WARNINGS ORDER BY id;

PROMPT == 7. Two more failed courses: warnings 2 and 3, then suspension
INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (7, 3, 105);
INSERT INTO USER1.EXAMRESULTS (id, registration_id, score) VALUES (32, 7, 30);
COMMIT;
EXEC USER1.PR_ISSUE_WARNINGS;
INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (8, 3, 101);
INSERT INTO USER1.EXAMRESULTS (id, registration_id, score) VALUES (33, 8, 20);
COMMIT;
EXEC USER1.PR_ISSUE_WARNINGS;
EXEC USER1.PR_SUSPEND_STUDENTS;
SELECT student_id, warning_reason, fail_count FROM USER1.WARNINGS ORDER BY id;
SELECT id, name, academic_status, total_credits FROM USER1.STUDENTS ORDER BY id;

PROMPT == 8. A suspended student cannot register
BEGIN
  INSERT INTO USER1.REGISTER (id, student_id, course_id) VALUES (22, 3, 102);
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: registration was allowed');
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Blocked as expected: ' || SQLERRM);
END;
/

PROMPT == 9. Least privilege: USER2 cannot delete or touch the audit trail
BEGIN
  EXECUTE IMMEDIATE 'DELETE FROM USER1.AUDITTRAIL';
  DBMS_OUTPUT.PUT_LINE('UNEXPECTED: delete was allowed');
EXCEPTION WHEN OTHERS THEN
  DBMS_OUTPUT.PUT_LINE('Blocked as expected: ' || SQLERRM);
END;
/

PROMPT == 10. Audit trail
SELECT id, table_name, operation, DBMS_LOB.SUBSTR(new_data, 80) AS new_data, DBMS_LOB.SUBSTR(old_data, 80) AS old_data
  FROM USER1.AUDITTRAIL ORDER BY id;

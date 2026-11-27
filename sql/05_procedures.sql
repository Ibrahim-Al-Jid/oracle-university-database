-- 05_procedures.sql
-- Run as USER1.

-- One warning per failed course from the second failure on (2nd, 3rd, 4th ...).
-- Safe to run repeatedly and after any number of new failures: it only adds the missing levels.
CREATE OR REPLACE PROCEDURE PR_ISSUE_WARNINGS
IS
BEGIN
  FOR rec IN (
      SELECT r.student_id, COUNT(*) AS fails
        FROM register r
        JOIN examresults er ON er.registration_id = r.id
       WHERE er.status = 'Fail'
       GROUP BY r.student_id
      HAVING COUNT(*) >= 2
  ) LOOP
      DECLARE
          v_last NUMBER;
      BEGIN
          SELECT NVL(MAX(fail_count), 0) INTO v_last
            FROM warnings WHERE student_id = rec.student_id;

          -- catch up: one warning for every failure level not warned yet (2, 3, 4 ...)
          FOR lvl IN GREATEST(v_last + 1, 2) .. rec.fails LOOP
              INSERT INTO warnings (student_id, warning_reason, fail_count, warning_date)
              VALUES (rec.student_id, 'Failed ' || lvl || ' courses', lvl, SYSDATE);
          END LOOP;
      END;
  END LOOP;
  COMMIT;
END;
/
SHOW ERRORS;

-- Suspend active students with 3 or more warnings and write one audit row each.
CREATE OR REPLACE PROCEDURE PR_SUSPEND_STUDENTS
IS
BEGIN
  FOR rec IN (
      SELECT w.student_id
        FROM warnings w
        JOIN students s ON s.id = w.student_id
       WHERE s.academic_status = 'Active'
       GROUP BY w.student_id
      HAVING COUNT(*) >= 3
  ) LOOP
      UPDATE students SET academic_status = 'Suspended' WHERE id = rec.student_id;

      INSERT INTO audittrail (table_name, operation, old_data, new_data)
      VALUES ('STUDENTS', 'UPDATE',
              TO_CLOB('student_id=' || rec.student_id || '; academic_status=Active'),
              TO_CLOB('student_id=' || rec.student_id || '; academic_status=Suspended'));
  END LOOP;
  COMMIT;
END;
/
SHOW ERRORS;

-- Prints a course report with pass/fail counts through DBMS_OUTPUT.
CREATE OR REPLACE PROCEDURE PR_COURSE_PERFORMANCE_REPORT (p_course_id IN NUMBER)
IS
    v_course_name courses.name%TYPE;
    v_pass  NUMBER := 0;
    v_fail  NUMBER := 0;
    v_total NUMBER := 0;
BEGIN
    SELECT name INTO v_course_name FROM courses WHERE id = p_course_id;

    DBMS_OUTPUT.PUT_LINE('Course Report: ' || v_course_name || ' (Course ID=' || p_course_id || ')');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');

    FOR rec IN (
        SELECT s.id AS student_id, s.name AS student_name, r.id AS registration_id,
               er.score, er.grade, er.status
          FROM register r
          JOIN students s ON s.id = r.student_id
          LEFT JOIN examresults er ON er.registration_id = r.id
         WHERE r.course_id = p_course_id
         ORDER BY s.id
    ) LOOP
        v_total := v_total + 1;
        IF rec.status = 'Pass' THEN v_pass := v_pass + 1;
        ELSIF rec.status = 'Fail' THEN v_fail := v_fail + 1;
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            'StudentID=' || rec.student_id ||
            ', Name='    || rec.student_name ||
            ', RegID='   || rec.registration_id ||
            ', Score='   || NVL(TO_CHAR(rec.score), 'N/A') ||
            ', Grade='   || NVL(rec.grade, 'N/A') ||
            ', Status='  || NVL(rec.status, 'NoResult'));
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total Students: ' || v_total);
    DBMS_OUTPUT.PUT_LINE('Passed: ' || v_pass);
    DBMS_OUTPUT.PUT_LINE('Failed: ' || v_fail);
    IF v_pass + v_fail > 0 THEN
        DBMS_OUTPUT.PUT_LINE('Pass rate: ' || ROUND(100 * v_pass / (v_pass + v_fail), 1) || '%');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('No such course found for Course ID=' || p_course_id);
END;
/
SHOW ERRORS;

-- 03_functions.sql
-- Run as USER1. Functions are pure (no DML), so they can be used inside SELECT.

CREATE OR REPLACE FUNCTION FN_CALC_GRADE (p_score IN NUMBER)
RETURN VARCHAR2
DETERMINISTIC
IS
BEGIN
    IF p_score IS NULL THEN RETURN NULL;
    ELSIF p_score >= 90 THEN RETURN 'A';
    ELSIF p_score >= 80 THEN RETURN 'B';
    ELSIF p_score >= 70 THEN RETURN 'C';
    ELSIF p_score >= 60 THEN RETURN 'D';
    ELSE RETURN 'F';
    END IF;
END;
/
SHOW ERRORS;

CREATE OR REPLACE FUNCTION FN_CALC_GPA (p_student_id IN NUMBER)
RETURN NUMBER
IS
    v_points  NUMBER;
    v_credits NUMBER;
BEGIN
    SELECT SUM(c.credit_hours *
               CASE er.grade WHEN 'A' THEN 4 WHEN 'B' THEN 3 WHEN 'C' THEN 2
                             WHEN 'D' THEN 1 ELSE 0 END),
           SUM(c.credit_hours)
      INTO v_points, v_credits
      FROM register r
      JOIN courses c      ON c.id = r.course_id
      JOIN examresults er ON er.registration_id = r.id
     WHERE r.student_id = p_student_id
       AND er.grade IS NOT NULL;

    IF v_credits IS NULL OR v_credits = 0 THEN
        RETURN NULL;
    END IF;
    RETURN ROUND(v_points / v_credits, 2);
END;
/
SHOW ERRORS;

-- 04_triggers.sql
-- Run as USER1 (after 02 and 03).

-- Suspended students cannot register.
CREATE OR REPLACE TRIGGER TRG_BLOCK_SUSPENDED
BEFORE INSERT ON REGISTER
FOR EACH ROW
DECLARE
    v_status STUDENTS.ACADEMIC_STATUS%TYPE;
BEGIN
    SELECT academic_status INTO v_status FROM students WHERE id = :NEW.student_id;
    IF v_status = 'Suspended' THEN
        RAISE_APPLICATION_ERROR(-20003, 'Registration blocked: student is suspended.');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;  -- the foreign key reports the missing student
END;
/
SHOW ERRORS;

-- Registration: block it unless the prerequisite course was passed.
CREATE OR REPLACE TRIGGER TRG_CHECK_PREREQ
BEFORE INSERT ON REGISTER
FOR EACH ROW
FOLLOWS TRG_BLOCK_SUSPENDED
DECLARE
    v_prereq_id COURSES.PREREQUISITE_COURSE_ID%TYPE;
    v_count     NUMBER;
BEGIN
    BEGIN
        SELECT prerequisite_course_id INTO v_prereq_id
          FROM courses WHERE id = :NEW.course_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Registration blocked: course ' || :NEW.course_id || ' does not exist.');
    END;

    IF v_prereq_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
          FROM register r
          JOIN examresults er ON er.registration_id = r.id
         WHERE r.student_id = :NEW.student_id
           AND r.course_id  = v_prereq_id
           AND er.status    = 'Pass';

        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Registration blocked: prerequisite course not completed.');
        END IF;
    END IF;
END;
/
SHOW ERRORS;

-- Audit: AFTER triggers, so only rows that really were inserted or deleted are logged.
CREATE OR REPLACE TRIGGER TRG_REGISTER_AUDIT_INS
AFTER INSERT ON REGISTER
FOR EACH ROW
BEGIN
    INSERT INTO audittrail (table_name, operation, old_data, new_data)
    VALUES ('REGISTER', 'INSERT', NULL,
            TO_CLOB('id=' || :NEW.id || '; student_id=' || :NEW.student_id || '; course_id=' || :NEW.course_id));
END;
/
SHOW ERRORS;

CREATE OR REPLACE TRIGGER TRG_REGISTER_AUDIT_DEL
AFTER DELETE ON REGISTER
FOR EACH ROW
BEGIN
    INSERT INTO audittrail (table_name, operation, old_data, new_data)
    VALUES ('REGISTER', 'DELETE',
            TO_CLOB('id=' || :OLD.id || '; student_id=' || :OLD.student_id || '; course_id=' || :OLD.course_id),
            NULL);
END;
/
SHOW ERRORS;

-- Exam results: grade and status always follow the score.
-- A newly passed course adds its credit hours to the student's total (and a changed result adjusts it).
CREATE OR REPLACE TRIGGER TRG_EXAMRESULT_GRADE
BEFORE INSERT OR UPDATE OF score ON EXAMRESULTS
FOR EACH ROW
BEGIN
    :NEW.grade  := FN_CALC_GRADE(:NEW.score);
    :NEW.status := CASE WHEN :NEW.grade = 'F' THEN 'Fail' ELSE 'Pass' END;
END;
/
SHOW ERRORS;

CREATE OR REPLACE TRIGGER TRG_EXAMRESULT_CREDITS
AFTER INSERT OR UPDATE OF score OR DELETE ON EXAMRESULTS
FOR EACH ROW
DECLARE
    v_student  REGISTER.STUDENT_ID%TYPE;
    v_credits  COURSES.CREDIT_HOURS%TYPE;
    v_delta    NUMBER := 0;
    v_reg      NUMBER := NVL(:NEW.registration_id, :OLD.registration_id);
BEGIN
    SELECT r.student_id, c.credit_hours INTO v_student, v_credits
      FROM register r JOIN courses c ON c.id = r.course_id
     WHERE r.id = v_reg;

    IF :NEW.status = 'Pass' AND (:OLD.status IS NULL OR :OLD.status <> 'Pass') THEN
        v_delta := v_credits;
    ELSIF :OLD.status = 'Pass' AND (:NEW.status IS NULL OR :NEW.status <> 'Pass') THEN
        v_delta := -v_credits;
    END IF;

    IF v_delta <> 0 THEN
        UPDATE students SET total_credits = total_credits + v_delta WHERE id = v_student;
    END IF;
END;
/
SHOW ERRORS;

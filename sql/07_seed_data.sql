-- 07_seed_data.sql
-- Run as USER1. Loads the base data. Exam results are inserted by the demo and tests.

DELETE FROM warnings;
DELETE FROM examresults;
DELETE FROM exams;
DELETE FROM register;
DELETE FROM audittrail;
DELETE FROM students;
DELETE FROM courses;
DELETE FROM professors;
COMMIT;

INSERT INTO professors (id, name, department) VALUES (1, 'Dr. Ahmed',   'DS');
INSERT INTO professors (id, name, department) VALUES (2, 'Dr. Elsayed', 'RSE');

INSERT INTO courses (id, name, professor_id, credit_hours, prerequisite_course_id) VALUES (101, 'Databases',        1, 3, NULL);
INSERT INTO courses (id, name, professor_id, credit_hours, prerequisite_course_id) VALUES (102, 'Adv Databases',    1, 3, 101);
INSERT INTO courses (id, name, professor_id, credit_hours, prerequisite_course_id) VALUES (103, 'AI For Beginners', 2, 3, NULL);
INSERT INTO courses (id, name, professor_id, credit_hours, prerequisite_course_id) VALUES (104, 'Networks',         2, 3, NULL);
INSERT INTO courses (id, name, professor_id, credit_hours, prerequisite_course_id) VALUES (105, 'Operating Systems',2, 3, NULL);

INSERT INTO students (id, name) VALUES (1, 'Omnya');
INSERT INTO students (id, name) VALUES (2, 'Yasmin');
INSERT INTO students (id, name) VALUES (3, 'Mohamed');
INSERT INTO students (id, name) VALUES (4, 'Ibrahim');
INSERT INTO students (id, name) VALUES (5, 'Bebars');

INSERT INTO register (id, student_id, course_id) VALUES (1, 1, 101);
INSERT INTO register (id, student_id, course_id) VALUES (2, 2, 101);
INSERT INTO register (id, student_id, course_id) VALUES (3, 3, 103);
INSERT INTO register (id, student_id, course_id) VALUES (4, 4, 101);
INSERT INTO register (id, student_id, course_id) VALUES (5, 5, 103);

COMMIT;

SELECT COUNT(*) AS students_count FROM students;
SELECT COUNT(*) AS register_count FROM register;

DROP SCHEMA IF EXISTS u CASCADE; CREATE SCHEMA u; SET search_path=u;
CREATE TABLE professors(id numeric primary key, name text not null, department text not null);
CREATE TABLE courses(id numeric primary key, name text not null, professor_id numeric not null references professors, credit_hours numeric not null check(credit_hours>0), prerequisite_course_id numeric references courses, check(prerequisite_course_id is null or prerequisite_course_id<>id));
CREATE TABLE students(id numeric primary key, name text not null, academic_status text default 'Active' not null check(academic_status in('Active','Suspended')), total_credits numeric default 0 not null check(total_credits>=0));
CREATE TABLE register(id numeric primary key, student_id numeric not null references students, course_id numeric not null references courses, unique(student_id,course_id));
CREATE TABLE examresults(id numeric primary key, registration_id numeric not null references register, score numeric not null check(score between 0 and 100), grade text, status text check(status in('Pass','Fail')), unique(registration_id));
CREATE TABLE audittrail(id serial primary key, table_name text, operation text, old_data text, new_data text);
CREATE TABLE warnings(id serial primary key, student_id numeric not null references students, warning_reason text, fail_count numeric not null);
CREATE FUNCTION fn_calc_grade(s numeric) RETURNS text AS $$ SELECT CASE WHEN s IS NULL THEN NULL WHEN s>=90 THEN 'A' WHEN s>=80 THEN 'B' WHEN s>=70 THEN 'C' WHEN s>=60 THEN 'D' ELSE 'F' END $$ LANGUAGE sql;
CREATE FUNCTION fn_calc_gpa(sid numeric) RETURNS numeric AS $$
 SELECT CASE WHEN sum(c.credit_hours) IS NULL OR sum(c.credit_hours)=0 THEN NULL ELSE round(sum(c.credit_hours*CASE er.grade WHEN 'A' THEN 4 WHEN 'B' THEN 3 WHEN 'C' THEN 2 WHEN 'D' THEN 1 ELSE 0 END)/sum(c.credit_hours),2) END
 FROM register r JOIN courses c ON c.id=r.course_id JOIN examresults er ON er.registration_id=r.id WHERE r.student_id=sid AND er.grade IS NOT NULL $$ LANGUAGE sql;
-- triggers (a_ prefix orders: Postgres fires alphabetically; mirrors FOLLOWS)
CREATE FUNCTION f_susp() RETURNS trigger AS $$ DECLARE v text; BEGIN SELECT academic_status INTO v FROM students WHERE id=NEW.student_id; IF v='Suspended' THEN RAISE EXCEPTION 'ORA-20003'; END IF; RETURN NEW; END $$ LANGUAGE plpgsql;
CREATE TRIGGER a_susp BEFORE INSERT ON register FOR EACH ROW EXECUTE FUNCTION f_susp();
CREATE FUNCTION f_prereq() RETURNS trigger AS $$ DECLARE p numeric; n int; BEGIN
 SELECT prerequisite_course_id INTO p FROM courses WHERE id=NEW.course_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'ORA-20002'; END IF;
 IF p IS NOT NULL THEN SELECT count(*) INTO n FROM register r JOIN examresults er ON er.registration_id=r.id WHERE r.student_id=NEW.student_id AND r.course_id=p AND er.status='Pass';
  IF n=0 THEN RAISE EXCEPTION 'ORA-20001'; END IF; END IF; RETURN NEW; END $$ LANGUAGE plpgsql;
CREATE TRIGGER b_prereq BEFORE INSERT ON register FOR EACH ROW EXECUTE FUNCTION f_prereq();
CREATE FUNCTION f_aud_i() RETURNS trigger AS $$ BEGIN INSERT INTO audittrail(table_name,operation,new_data) VALUES('REGISTER','INSERT','id='||NEW.id||'; student_id='||NEW.student_id||'; course_id='||NEW.course_id); RETURN NEW; END $$ LANGUAGE plpgsql;
CREATE TRIGGER c_aud_i AFTER INSERT ON register FOR EACH ROW EXECUTE FUNCTION f_aud_i();
CREATE FUNCTION f_aud_d() RETURNS trigger AS $$ BEGIN INSERT INTO audittrail(table_name,operation,old_data) VALUES('REGISTER','DELETE','id='||OLD.id||'; student_id='||OLD.student_id||'; course_id='||OLD.course_id); RETURN OLD; END $$ LANGUAGE plpgsql;
CREATE TRIGGER c_aud_d AFTER DELETE ON register FOR EACH ROW EXECUTE FUNCTION f_aud_d();
CREATE FUNCTION f_grade() RETURNS trigger AS $$ BEGIN NEW.grade:=fn_calc_grade(NEW.score); NEW.status:=CASE WHEN NEW.grade='F' THEN 'Fail' ELSE 'Pass' END; RETURN NEW; END $$ LANGUAGE plpgsql;
CREATE TRIGGER a_grade BEFORE INSERT OR UPDATE OF score ON examresults FOR EACH ROW EXECUTE FUNCTION f_grade();
CREATE FUNCTION f_credits() RETURNS trigger AS $$ DECLARE sid numeric; cr numeric; d numeric:=0; reg numeric; ns text; os text; BEGIN
 IF TG_OP='DELETE' THEN reg:=OLD.registration_id; os:=OLD.status; ns:=NULL; ELSIF TG_OP='INSERT' THEN reg:=NEW.registration_id; ns:=NEW.status; os:=NULL; ELSE reg:=NEW.registration_id; ns:=NEW.status; os:=OLD.status; END IF;
 SELECT r.student_id,c.credit_hours INTO sid,cr FROM register r JOIN courses c ON c.id=r.course_id WHERE r.id=reg;
 IF ns='Pass' AND (os IS NULL OR os<>'Pass') THEN d:=cr; ELSIF os='Pass' AND (ns IS NULL OR ns<>'Pass') THEN d:=-cr; END IF;
 IF d<>0 THEN UPDATE students SET total_credits=total_credits+d WHERE id=sid; END IF; RETURN NULL; END $$ LANGUAGE plpgsql;
CREATE TRIGGER c_credits AFTER INSERT OR UPDATE OF score OR DELETE ON examresults FOR EACH ROW EXECUTE FUNCTION f_credits();
CREATE FUNCTION pr_issue_warnings() RETURNS void AS $$ DECLARE rec record; last numeric; l int; BEGIN
 FOR rec IN SELECT r.student_id, count(*) fails FROM register r JOIN examresults er ON er.registration_id=r.id WHERE er.status='Fail' GROUP BY r.student_id HAVING count(*)>=2 LOOP
  SELECT coalesce(max(fail_count),0) INTO last FROM warnings WHERE student_id=rec.student_id;
  FOR l IN greatest(last+1,2)..rec.fails LOOP INSERT INTO warnings(student_id,warning_reason,fail_count) VALUES(rec.student_id,'Failed '||l||' courses',l); END LOOP;
 END LOOP; END $$ LANGUAGE plpgsql;
CREATE FUNCTION pr_suspend_students() RETURNS void AS $$ DECLARE rec record; BEGIN
 FOR rec IN SELECT w.student_id FROM warnings w JOIN students s ON s.id=w.student_id WHERE s.academic_status='Active' GROUP BY w.student_id HAVING count(*)>=3 LOOP
  UPDATE students SET academic_status='Suspended' WHERE id=rec.student_id;
  INSERT INTO audittrail(table_name,operation,old_data,new_data) VALUES('STUDENTS','UPDATE','student_id='||rec.student_id||'; academic_status=Active','student_id='||rec.student_id||'; academic_status=Suspended');
 END LOOP; END $$ LANGUAGE plpgsql;

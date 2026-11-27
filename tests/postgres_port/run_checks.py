"""Behaviour check: runs the project's logic on a throwaway PostgreSQL (pip install pgserver psycopg2-binary).
This is a PostgreSQL port of the Oracle scripts (port.sql), used because Oracle XE was not available.
It mirrors the checks in sql/09_tests.sql. It does not test Oracle syntax."""
import os, pgserver, psycopg2, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
srv = pgserver.get_server(tempfile.mkdtemp())
c = psycopg2.connect(srv.get_uri()); c.autocommit = True; cur = c.cursor()
cur.execute(open(os.path.join(HERE, 'port.sql')).read())
res = [0, 0]
def chk(name, ok):
    res[0 if ok else 1] += 1; print('PASS' if ok else 'FAIL', name)
def q(sql, *a):
    cur.execute(sql, a or None)
    try: return cur.fetchall()
    except Exception: return None
def err(sql):
    try: cur.execute(sql); return 0
    except Exception as e: return str(e).split('\n')[0]
cur.execute(open(os.path.join(HERE,'seed.sql')).read())
set_path=lambda: cur.execute('SET search_path=u')
set_path()
G=lambda s: q('select fn_calc_grade(%s)',s)[0][0]
for s,e in [(100,'A'),(90,'A'),(89.5,'B'),(80,'B'),(79.9,'C'),(60,'D'),(59.99,'F'),(0,'F')]: chk(f'grade {s}={e}',G(s)==e)
cur.execute("insert into examresults(id,registration_id,score) values(1,1,85)")
chk('grade B',q('select grade from examresults where id=1')[0][0]=='B')
chk('Pass',q('select status from examresults where id=1')[0][0]=='Pass')
cr=lambda i:q('select total_credits from students where id=%s',i)[0][0]
chk('3 credits',cr(1)==3)
cur.execute("update examresults set score=50 where id=1"); chk('Fail',q('select status from examresults where id=1')[0][0]=='Fail'); chk('credits removed',cr(1)==0)
cur.execute("update examresults set score=95 where id=1"); chk('credits restored',cr(1)==3)
chk('unique result',err("insert into examresults(id,registration_id,score) values(2,1,70)")!=0)
chk('score>100',err("insert into examresults(id,registration_id,score) values(3,2,101)")!=0)
chk('dup registration',err("insert into register values(50,1,101)")!=0)
n=q('select count(*) from audittrail')[0][0]
chk('prereq blocks',err("insert into register values(51,4,102)")=='ORA-20001' or 'ORA-20001' in str(err("insert into register values(51,4,102)")))
chk('blocked not audited',q('select count(*) from audittrail')[0][0]==n)
chk('student1 may register',err("insert into register values(52,1,102)")==0)
chk('unknown course', 'ORA-20002' in str(err("insert into register values(53,1,999)")))
chk('insert audited',q("select count(*) from audittrail where operation='INSERT' and new_data like 'id=52;%'")[0][0]==1)
cur.execute("delete from register where id=52")
chk('delete audited',q("select count(*) from audittrail where operation='DELETE' and old_data like 'id=52;%'")[0][0]==1)
chk('gpa 4',q('select fn_calc_gpa(1)')[0][0]==4); chk('gpa null',q('select fn_calc_gpa(5)')[0][0] is None)
for r in [(60,3,104),(61,3,105),(62,3,101)]: cur.execute("insert into register values(%s,%s,%s)",r)
cur.execute("insert into examresults(id,registration_id,score) values(10,3,40),(11,60,30)")
cur.execute("select pr_issue_warnings()"); cur.execute("select pr_issue_warnings()")
chk('1 warning idempotent',q('select count(*) from warnings where student_id=3')[0][0]==1)
cur.execute("insert into examresults(id,registration_id,score) values(12,61,20),(13,62,10)")
cur.execute("select pr_issue_warnings()")
chk('3 warnings',q('select count(*) from warnings where student_id=3')[0][0]==3)
n=q("select count(*) from audittrail where table_name='STUDENTS'")[0][0]
cur.execute("select pr_suspend_students()"); cur.execute("select pr_suspend_students()")
chk('suspended',q('select academic_status from students where id=3')[0][0]=='Suspended')
chk('audited once',q("select count(*) from audittrail where table_name='STUDENTS'")[0][0]==n+1)
chk('suspended blocked first','ORA-20003' in str(err("insert into register values(63,3,102)")))
print('------------------------------')
print(f'Passed: {res[0]}   Failed: {res[1]}')
raise SystemExit(1 if res[1] else 0)

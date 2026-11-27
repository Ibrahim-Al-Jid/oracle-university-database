# Oracle University Database

**English | [العربية](README.ar.md)**

A university registration database for Oracle XE, written in SQL and PL/SQL. It covers users and privileges, a constrained schema, triggers (prerequisites, audit, grades), functions, procedures, and a row-locking lab. Everything runs from one script and checks itself.

## What it does

- **Registration with rules.** A student cannot register for a course until the prerequisite is passed, and a suspended student cannot register at all.
- **Automatic grading.** Insert a score and a trigger sets the grade (A to F) and Pass/Fail. Passing adds the course credit hours to the student, and changing a score adjusts them.
- **Audit trail.** Every registration insert and delete is logged, and so is every suspension.
- **Warnings and suspension.** `PR_ISSUE_WARNINGS` warns a student from the second failed course on. `PR_SUSPEND_STUDENTS` suspends students with three warnings. Both are safe to run repeatedly.
- **Least privilege.** `USER1` owns the schema. `USER2` is the app user and can read, register and record results, but cannot delete data or change the audit trail.

## Requirements

- Oracle Database XE 18c or newer with the `XEPDB1` pluggable database
- SQL*Plus, and a SYSDBA login on the machine running the database

## Run it

```bash
cd sql
sqlplus / as sysdba @run_all.sql
```

`run_all.sql` creates the users, builds the schema, runs the 30 self-checks in `09_tests.sql`, then runs the demo as `USER2`. Passwords for the lab users are set at the top of `sql/01_admin_users.sql`. Change them there. The script drops and recreates `MANAGER`, `USER1` and `USER2`, so use a lab database.

To run one step by hand, connect as the user named in the header of each file and run it with `@`.

## Project layout

```
sql/
  run_all.sql           run everything in the right order
  01_admin_users.sql    SYSDBA: users and privileges
  02_schema.sql         USER1: tables and constraints
  03_functions.sql      USER1: FN_CALC_GRADE, FN_CALC_GPA
  04_triggers.sql       USER1: prerequisite, suspended, audit, grade and credit triggers
  05_procedures.sql     USER1: warnings, suspension, course report
  06_grants.sql         USER1: what USER2 may do
  07_seed_data.sql      USER1: base data
  08_demo.sql           USER2: guided walkthrough
  09_tests.sql          USER1: 30 self-checking tests
  10_locking_demo.sql   bonus: watch a row lock between two sessions
tests/postgres_port/    behaviour check of the same logic on PostgreSQL
docs/design.md          tables, rules and design choices
results/                output of the logic check
```

## How it was checked

Oracle XE needs more memory than the review machine had, so the Oracle scripts were not executed end to end there. What was done instead:

- A PostgreSQL port of the same tables, triggers and procedures was built (`tests/postgres_port/`) and the 30 checks were run against it: **30 passed, 0 failed** (`results/logic_check_postgres_port.txt`). This proves the rules and the data flow.
- The Oracle syntax was reviewed line by line. It has not been compiled on Oracle.

Please run `sqlplus / as sysdba @sql/run_all.sql` once on your XE and open an issue if anything differs. `09_tests.sql` prints PASS or FAIL for every check.

```bash
pip install pgserver psycopg2-binary
python tests/postgres_port/run_checks.py
```

## What changed from the first version

The original scripts could not run in the documented order. These are the fixes:

- Seeding ran as `USER2`, which had no `DELETE` right and no access to `EXAMS` or `EXAMRESULTS`, so it failed. The owner now seeds, and `USER2` gets exactly the rights it needs, including `EXECUTE` on the functions and procedures (before, every call failed).
- The demo registered the same student for the same course twice, which broke the unique constraint, so the "fails two courses" demo could not work. The demo was rewritten around a scenario that does.
- `FN_CALC_GRADE` turned a score such as 89.5 into an F, and it changed data, so it could not be used in a query. It is now a pure function (`score` in, grade out) and a trigger applies it.
- Warnings were duplicated on every run, so suspension could fire too early, and it was never demonstrated. Fixed and shown in the demo.
- `total_credits` was never updated. It now follows passed courses.
- The audit trigger was `BEFORE INSERT`, so it logged inserts that then failed. It is `AFTER` now.
- A registration for a missing course gave a raw `ORA-01403`. It now says the course does not exist.
- Removed the unused `DBUserCreationLog` table, the `GRANT ANY PRIVILEGE` rights for `MANAGER`, and the repeated container step. Added one result per registration (the unique constraint that was only a comment).

## License

MIT. See [LICENSE](LICENSE).

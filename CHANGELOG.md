# Changelog

**English | [العربية](CHANGELOG.ar.md)**

All notable changes to this repository, newest first.

## 2026-11-27 overhaul

A full review of the project. Each item below was checked against the code and data in this repository.

### What was wrong

- Grants were wrong, so the seed script and the demo failed with permission errors.
- The unique-violation demo did not work.
- A score of 89.5 graded as F because of a gap between grade ranges.
- The scripts had no single run order.

### What was fixed

- Grants fixed, so seed and demo run.
- Unique-violation demo fixed.
- Grade gap fixed: 89.5 now grades correctly.
- One-command run order via sql/run_all.sql.

### What was removed

- The duplicated demo.

### What was added

- Rule: a suspended student cannot register.
- Rule: credit hours follow passed courses.
- sql/09_tests.sql with PASS/FAIL output; 30 checks pass on the PostgreSQL port in tests/postgres_port (not run on Oracle XE here).
- docs/design.md, English and Arabic README, social preview.

## Original version

Initial version (2026-02-23): a README and a setup script uploaded as separate files.

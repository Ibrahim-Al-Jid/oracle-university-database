# Design

## Tables

```mermaid
erDiagram
    PROFESSORS ||--o{ COURSES : teaches
    COURSES ||--o{ COURSES : "is prerequisite of"
    COURSES ||--o{ REGISTER : has
    STUDENTS ||--o{ REGISTER : makes
    COURSES ||--o{ EXAMS : schedules
    REGISTER ||--o| EXAMRESULTS : "has one result"
    STUDENTS ||--o{ WARNINGS : receives
```

`AuditTrail` stands alone. It records changes to `Register` and `Students`.

## Rules and where they live

| Rule | Where |
|---|---|
| Prerequisite must be passed before registering | `TRG_CHECK_PREREQ` |
| Suspended students cannot register | `TRG_BLOCK_SUSPENDED` (fires before the prerequisite check) |
| One student, one registration per course | `UQ_STUDENT_COURSE` |
| One final result per registration | `UQ_EXAMRESULTS_REG` |
| Grade and Pass/Fail follow the score (A 90+, B 80+, C 70+, D 60+, else F) | `FN_CALC_GRADE`, `TRG_EXAMRESULT_GRADE` |
| Passed courses count toward `total_credits` | `TRG_EXAMRESULT_CREDITS` |
| Register inserts and deletes are audited | `TRG_REGISTER_AUDIT_INS`, `TRG_REGISTER_AUDIT_DEL` |
| Warning from the 2nd failed course on, suspension at 3 warnings | `PR_ISSUE_WARNINGS`, `PR_SUSPEND_STUDENTS` |

## Choices

- `USER1` owns every object and does its own grants. No `GRANT ANY` privilege is needed anywhere.
- Functions never change data, so they work inside `SELECT`.
- Triggers do the bookkeeping (grade, credits, audit), so no caller can forget it.
- Procedures commit their own work and can be run repeatedly.
- Passing exam results are not deleted from the demo because `USER2` has no `DELETE` right. The seed script (owner) resets the data.
- Lab limits: passwords are lab defaults, and the scripts drop and recreate the lab users.

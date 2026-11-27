-- 10_locking_demo.sql
-- Bonus: watch a row lock. Needs two sessions as USER2 plus one as USER1.
--
-- Session A (USER2):   UPDATE USER1.STUDENTS SET name = 'Omnya A.' WHERE id = 1;   -- no COMMIT yet
-- Session B (USER2):   UPDATE USER1.STUDENTS SET name = 'Omnya B.' WHERE id = 1;   -- hangs, waiting on A
-- Session C (USER1):   run this script. It shows B waiting and A as the blocker.
-- Session A:           ROLLBACK;   -- B finishes. Then ROLLBACK in B as well.

SET LINESIZE 140
COLUMN username FORMAT A10
COLUMN event    FORMAT A40

SELECT s.sid AS waiting_sid, s.username AS waiting_user,
       s.blocking_session AS blocker_sid, b.username AS blocker_user,
       s.event, s.seconds_in_wait
  FROM v$session s
  LEFT JOIN v$session b ON b.sid = s.blocking_session
 WHERE s.username = 'USER2'
   AND s.blocking_session IS NOT NULL;

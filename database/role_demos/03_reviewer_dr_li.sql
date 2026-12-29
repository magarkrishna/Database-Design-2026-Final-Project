-- Role demo: Reviewer - Dr. Li Ming (rev_li).
-- Connection: Workbench connection "Reviewer - Dr. Li", default schema scholarship_db.
-- What it shows: a reviewer can read only their own assignments and scores plus the scoring
-- criteria, can insert reviews/scores only for their own assignments, and is blocked from
-- base tables and other reviewers' data.
-- Run the allowed queries first; run the permission checks one line at a time.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the grants for this reviewer account.
SHOW GRANTS FOR CURRENT_USER();

-- Read own assignments (allowed through v_reviewer_assignments).
SELECT assignment_id, application_id, student_name, student_dept, scholarship_name,
       assignment_status, conflict_flag, review_id, recommendation
FROM v_reviewer_assignments ORDER BY assignment_id;

-- Read own scores only (allowed through v_reviewer_scores).
SELECT review_id, assignment_id, criterion_name, weight, max_score, score
FROM v_reviewer_scores ORDER BY review_id, criterion_id;

-- Read the scoring criteria (allowed through cycle_criterion).
SELECT criterion_id, cycle_id, criterion_name, weight, max_score
FROM cycle_criterion WHERE cycle_id = 9 ORDER BY criterion_id;

-- Permission checks: these are expected to fail with a red error.
-- Run them one at a time in Workbench so the rest of the script is not skipped.

-- Expected error: 1142 SELECT command denied for table review.
SELECT COUNT(*) FROM review;

-- Expected error: 1142 SELECT command denied for table review_score.
SELECT COUNT(*) FROM review_score;

-- Expected error: 1142 SELECT command denied for table review_assignment.
SELECT COUNT(*) FROM review_assignment;

-- Expected error: 1142 SELECT command denied for table student.
SELECT phone FROM student LIMIT 1;

-- Expected error: 1644 Reviewers may only review their own assignments.
-- Assignment 100 belongs to reviewer 4; the trigger rejects the insert and changes nothing.
INSERT INTO review (assignment_id, recommendation, overall_comment)
VALUES (100, 'award', 'Not my assignment');

-- Expected error: 1644 Reviewers may only score their own reviews.
-- Review 2 belongs to reviewer 2; the trigger rejects the insert and changes nothing.
INSERT INTO review_score (review_id, criterion_id, score)
VALUES (2, 1, 90);

-- Expected error: 1142 UPDATE command denied for table review_assignment.
UPDATE review_assignment SET status = 'declined';

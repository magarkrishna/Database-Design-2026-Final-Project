-- Role demo: Committee - Prof. Wang (com_wang).
-- Connection: Workbench connection "Committee - Prof. Wang", default schema scholarship_db.
-- What it shows: the coordinator/committee account can read management views, manage cycles
-- and criteria, and call the allocation procedure, but cannot read the student base table
-- or edit derived fields such as conflict_flag.
-- Run the allowed queries first; run the permission checks one line at a time.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the grants for this committee account.
SHOW GRANTS FOR CURRENT_USER();

-- Read all applications through the committee view.
SELECT COUNT(*) AS application_summary_rows FROM v_application_summary;

SELECT status, COUNT(*) AS applications
FROM v_application_summary GROUP BY status ORDER BY status;

-- Read the ranking of cycle 9.
SELECT cycle_id, rank_no, application_id, student_id, student_name, review_count, final_score
FROM v_cycle_ranking WHERE cycle_id = 9 ORDER BY rank_no;

-- Read assignment details and eligibility counts.
SELECT COUNT(*) AS assignment_detail_rows FROM v_assignment_details;
SELECT COUNT(*) AS eligible_students_cycle_11 FROM v_cycle_eligibility WHERE cycle_id = 11;

-- Read the status history and audit log (allowed for the committee).
SELECT COUNT(*) AS status_log_rows FROM application_status_log;
SELECT COUNT(*) AS audit_rows FROM audit_log;

-- Permission checks: these are expected to fail with a red error.
-- Run them one at a time in Workbench so the rest of the script is not skipped.

-- Expected error: 1142 SELECT command denied for table student (contact data is private).
SELECT COUNT(*) FROM student;

-- Expected error: 1142 SELECT command denied for table application.
SELECT COUNT(*) FROM application;

-- Expected error: 1143 UPDATE command denied for column conflict_flag.
-- conflict_flag is derived by a trigger and the committee only has UPDATE on status/due_date.
UPDATE review_assignment SET conflict_flag = 0 WHERE assignment_id = 86;

-- Safe validation demo: cycle 12 is a draft, so allocation is rejected and nothing changes.
CALL sp_allocate_scholarships(12, @awarded_count);

-- Optional: allocation on cycle 9 changes data by creating three awards.
-- To try it, uncomment these lines and rebuild with database/run_all.ps1 afterwards.
-- CALL sp_allocate_scholarships(9, @awarded_count);
-- SELECT @awarded_count AS awards_created;

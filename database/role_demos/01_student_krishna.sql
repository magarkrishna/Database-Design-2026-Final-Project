-- Role demo: Student - Krishna (s20243120001).
-- Connection: Workbench connection "Student - Krishna", default schema scholarship_db.
-- What it shows: a student can read only their own applications and documents plus open
-- cycles, can use the safe search and application procedure, and cannot read or modify
-- base tables directly.
-- Run the allowed queries first; run the permission checks one line at a time.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the grants for this student account.
SHOW GRANTS FOR CURRENT_USER();

-- Read open scholarship cycles (allowed through the v_open_cycles view).
SELECT cycle_id, scholarship_code, scholarship_name, term_name, quota, award_amount, deadline
FROM v_open_cycles ORDER BY deadline;

-- Read own applications only (allowed through v_student_own_applications).
SELECT application_id, cycle_id, scholarship_name, term_name, status, submitted_at
FROM v_student_own_applications ORDER BY application_id;

-- Read own documents only (allowed through v_student_own_documents).
SELECT doc_id, application_id, doc_type, verification_status
FROM v_student_own_documents ORDER BY doc_id;

-- Safe student search: returns only student_id, full_name and dept_id (no email or phone).
CALL sp_find_student_safe('MAGAR');

-- Empty or short input returns no rows.
CALL sp_find_student_safe('');

-- The SQL injection payload is treated as plain text, so it returns no rows.
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');

-- Safe write path: students may call sp_submit_application only for themselves.
-- This call fails because the student_id belongs to another student; nothing is changed.
CALL sp_submit_application('20243120018', 11, 'Spoof test', 15000, 'x.pdf', NULL, @new_id);

-- Permission checks: these are expected to fail with a red error.
-- Run them one at a time in Workbench so the rest of the script is not skipped.

-- Expected error: 1370 execute command denied; the vulnerable procedure is DBA-only.
CALL sp_find_student_unsafe('MAGAR');

-- Expected error: 1142 DELETE command denied for table application.
DELETE FROM application WHERE application_id = 1;

-- Expected error: 1142 UPDATE command denied for table application.
UPDATE application SET status = 'awarded' WHERE application_id = 1;

-- Expected error: 1142 SELECT command denied for table application.
SELECT * FROM application;

-- Expected error: 1142 SELECT command denied for table student.
SELECT * FROM student;

-- Optional: a successful application changes data. To try it during a demo, uncomment these
-- lines and rebuild with database/run_all.ps1 afterwards.
-- CALL sp_submit_application('20243120001', 11, 'Demo statement', 15000, 'docs/demo/transcript.pdf', NULL, @new_id);
-- SELECT @new_id AS new_application_id;

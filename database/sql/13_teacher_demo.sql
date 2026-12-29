-- File    : 13_teacher_demo.sql
-- Purpose : Ready-to-run answers for the teacher's question list.
-- When to run: during the Q&A or live demo when the teacher asks about the data, SQL queries,
--   ranking, final score, payments, balance, permissions, triggers, SQL injection or indexes.
-- How to run: connect as root in MySQL Workbench, open this file, and execute the whole script
--   or select only the section you need. From a terminal:
--   mysql -u root -p --table scholarship_db < sql/13_teacher_demo.sql
-- Safety: every statement is read-only or wrapped in START TRANSACTION ... ROLLBACK, so the
--   demo data is not changed. The two error demos at the end of section 8 are comments and
--   should be run separately when the teacher asks for them.

USE scholarship_db;

-- Section 1: show data and basic counts.
-- What it does: counts rows in the main tables and shows sample student and term-record rows.
-- When the teacher asks: "show me your data in code, not in the website", "how many records
-- do you have?", "show me the student table".
SELECT 'student' AS table_name, COUNT(*) AS rows_count FROM student
UNION ALL SELECT 'student_term_record', COUNT(*) FROM student_term_record
UNION ALL SELECT 'application', COUNT(*) FROM application
UNION ALL SELECT 'application_document', COUNT(*) FROM application_document
UNION ALL SELECT 'review_assignment', COUNT(*) FROM review_assignment
UNION ALL SELECT 'review', COUNT(*) FROM review
UNION ALL SELECT 'review_score', COUNT(*) FROM review_score
UNION ALL SELECT 'award', COUNT(*) FROM award
UNION ALL SELECT 'disbursement', COUNT(*) FROM disbursement;

-- Shows five student rows so the teacher can see real columns and values.
SELECT student_id, full_name, email, dept_id, enrollment_year, status
FROM student ORDER BY student_id LIMIT 5;

-- Shows one student's GPA and credit records; cumulative GPA is derived from these rows.
SELECT s.student_id, s.full_name, r.term_id, r.gpa, r.credits_attempted, r.credits_earned
FROM student s JOIN student_term_record r ON r.student_id = s.student_id
WHERE s.student_id = '20243120001' ORDER BY r.term_id;

-- Section 2: available scholarships and cycles.
-- What it does: lists open scholarship cycles first, then every scholarship programme with
-- its cycle details.
-- When the teacher asks: "show all available scholarships/courses", "what is open now?",
-- "show upcoming events" (in this project the equivalent of upcoming events is open cycles).
SELECT cycle_id, scholarship_code, scholarship_name, category_name, term_name,
       quota, award_amount, open_date, deadline
FROM v_open_cycles ORDER BY deadline;

SELECT sc.scholarship_id, sc.scholarship_code, sc.scholarship_name, sc.sponsor,
       c.cycle_id, c.status, t.term_name, c.quota, c.award_amount, c.deadline
FROM scholarship sc
JOIN scholarship_cycle c ON c.scholarship_id = sc.scholarship_id
JOIN academic_term t ON t.term_id = c.term_id
ORDER BY c.cycle_id DESC;

-- A valid query that returns zero rows; useful when the teacher asks about querying data
-- that does not exist.
-- When the teacher asks: "show data that is not in the table" or "run a query with no results".
SELECT application_id, student_id, status
FROM application WHERE status = 'withdrawn';

-- Section 3: ranking and final score.
-- What it does: shows the dense rank and weighted final score of the six reviewed candidates
-- in cycle 9, then the final-score view for those applications and one function call.
-- When the teacher asks: "show the ranking query", "show the final score and run it",
-- "how is the score calculated?", "show a view/function".
SELECT cycle_id, rank_no, application_id, student_id, student_name,
       review_count, final_score
FROM v_cycle_ranking WHERE cycle_id = 9 ORDER BY rank_no;

SELECT application_id, review_count, final_score
FROM v_application_score
WHERE application_id IN (42, 43, 44, 45, 46, 47)
ORDER BY final_score DESC;

-- Calls the helper function directly for application 46; result is 83.00.
SELECT fn_application_score(46) AS application_46_final_score;

-- Section 4: payments and balance for one student.
-- What it does: shows awards, payment records and a manual balance calculation for
-- Magar Krishna (20243120001).
-- When the teacher asks: "show payment data for a specific student", "show the payment
-- history", "show the balance calculation", "which student got how much?"
SELECT award_id, scholarship_name, term_name, rank_no, amount,
       paid_total, committed_total, remaining_amount, status
FROM v_finance_awards
WHERE student_id = '20243120001' ORDER BY award_id;

SELECT d.disbursement_id, f.scholarship_name, d.installment_no, d.amount,
       d.method, d.reference_no, d.paid_date, d.status
FROM disbursement d JOIN v_finance_awards f ON f.award_id = d.award_id
WHERE f.student_id = '20243120001' ORDER BY d.disbursement_id;

-- Calculates the balance directly from award and disbursement rows.
-- The view v_finance_awards uses the same idea: amount minus paid and scheduled payments.
-- When the teacher asks: "show the procedure/function that calculates the balance."
SELECT aw.award_id, s.full_name, aw.amount,
       COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS committed,
       aw.amount - COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS balance
FROM award aw
JOIN application a ON a.application_id = aw.application_id
JOIN student s ON s.student_id = a.student_id
LEFT JOIN disbursement d ON d.award_id = aw.award_id
WHERE aw.award_id = 21
GROUP BY aw.award_id, s.full_name, aw.amount;

-- Section 5: coordinator, committee and permissions.
-- What it does: shows the grants for the coordinator/committee account, a student account
-- and a reviewer account, then queries the views available to the committee.
-- When the teacher asks: "show the coordinator part in the database", "what can the committee
-- do?", "show that a student cannot modify/delete data", "show user roles and privileges".
SHOW GRANTS FOR 'com_wang'@'localhost';
SHOW GRANTS FOR 's20243120001'@'localhost';
SHOW GRANTS FOR 'rev_li'@'localhost';

SELECT status, COUNT(*) AS applications FROM application GROUP BY status ORDER BY status;
SELECT COUNT(*) AS application_summary_rows FROM v_application_summary;
SELECT COUNT(*) AS eligible_students_cycle_11 FROM v_cycle_eligibility WHERE cycle_id = 11;

-- Section 6: stored routines and triggers.
-- What it does: lists all procedures, functions and triggers in the database.
-- When the teacher asks: "show your stored procedure/function", "show the trigger list",
-- "what routines are in your project?"
SHOW PROCEDURE STATUS WHERE Db = 'scholarship_db';
SHOW FUNCTION STATUS WHERE Db = 'scholarship_db';
SHOW TRIGGERS FROM scholarship_db;

-- Section 7: rollback, status-log trigger and audit trigger.
-- Each block starts a transaction, makes one change, shows the result and rolls back.
-- When the teacher asks: "show rollback/ACID", "demo a trigger", "show an audit log".

-- C1: value before the update, inside the transaction and after ROLLBACK.
START TRANSACTION;
SELECT default_amount AS before_update FROM scholarship_category WHERE category_id = 1;
UPDATE scholarship_category SET default_amount = 9999.00 WHERE category_id = 1;
SELECT default_amount AS inside_transaction FROM scholarship_category WHERE category_id = 1;
ROLLBACK;
SELECT default_amount AS after_rollback FROM scholarship_category WHERE category_id = 1;

-- C2: updating an application status fires trg_application_after_update, which inserts a
-- history row into application_status_log. ROLLBACK removes both the update and the log row.
START TRANSACTION;
UPDATE application SET status = 'shortlisted' WHERE application_id = 52;
SELECT old_status, new_status, changed_by, note
FROM application_status_log WHERE application_id = 52 ORDER BY log_id DESC LIMIT 1;
ROLLBACK;

-- C3: updating an award fires the audit triggers, which write old and new values as JSON
-- into audit_log. ROLLBACK removes both the update and the audit row.
START TRANSACTION;
UPDATE award SET status = 'pending' WHERE award_id = 1;
SELECT table_name, record_pk, action,
       JSON_EXTRACT(old_value, '$.status') AS old_status,
       JSON_EXTRACT(new_value, '$.status') AS new_status,
       changed_by
FROM audit_log ORDER BY log_id DESC LIMIT 1;
ROLLBACK;

-- Section 8: foreign keys and delete cascade.
-- What it does: lists every foreign key and its DELETE/UPDATE rule, then shows ON DELETE
-- CASCADE inside a transaction (delete review 1, which removes its review_score rows) and
-- rolls everything back.
-- When the teacher asks: "what happens if you delete a student?", "what is cascade?",
-- "how does entity integrity work?", "which tables have foreign keys?"
SELECT rc.TABLE_NAME, rc.CONSTRAINT_NAME, rc.REFERENCED_TABLE_NAME,
       rc.DELETE_RULE, rc.UPDATE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS rc
WHERE rc.CONSTRAINT_SCHEMA = 'scholarship_db'
ORDER BY rc.REFERENCED_TABLE_NAME, rc.TABLE_NAME, rc.CONSTRAINT_NAME;

START TRANSACTION;
SELECT COUNT(*) AS review_1_scores_before FROM review_score WHERE review_id = 1;
DELETE FROM review WHERE review_id = 1;
SELECT COUNT(*) AS review_1_scores_after_delete FROM review_score WHERE review_id = 1;
ROLLBACK;
SELECT COUNT(*) AS review_1_scores_after_rollback FROM review_score WHERE review_id = 1;

-- Error demos: run these separately only when the teacher asks to see the error message.
-- Deleting a student is blocked by foreign keys from app_account, application and
-- student_term_record (NO ACTION). Expected error: 1451 Cannot delete or update a parent row.
-- START TRANSACTION;
-- DELETE FROM student WHERE student_id = '20243120001';
-- ROLLBACK;
--
-- The score trigger rejects values above the criterion maximum. Expected error: 1644.
-- UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;

-- Section 9: constraints and password storage.
-- What it does: counts constraints by type, describes app_account, checks that no application
-- table has a password column, and shows only the MySQL username, host and auth plugin.
-- When the teacher asks: "show the constraints", "show me the password", "where are passwords
-- stored?", "are passwords in plain text?"
SELECT CONSTRAINT_TYPE, COUNT(*) AS constraints_count
FROM information_schema.TABLE_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'scholarship_db'
GROUP BY CONSTRAINT_TYPE ORDER BY CONSTRAINT_TYPE;

DESCRIBE app_account;
SELECT COUNT(*) AS password_columns_in_app_tables
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'scholarship_db' AND COLUMN_NAME LIKE '%password%';

SELECT user, host, plugin
FROM mysql.user
WHERE user IN ('s20243120001', 's20243120018', 'rev_li', 'com_wang', 'fin_zhao', 'admin_app')
ORDER BY user;

-- Section 10: SQL injection demonstration.
-- What it does: compares the safe prepared procedure with the vulnerable string-built
-- procedure using the same search input and the same injection payload.
-- Run this section as root in Workbench. When the teacher asks: "show SQL injection",
-- "can you demonstrate SQL injection?", "how do you prevent it?"
-- Expected: MAGAR returns 1 non-PII row; empty input returns 0; safe payload returns 0;
-- unsafe payload returns all 80 students (only root/admin has EXECUTE on the unsafe procedure).
CALL sp_find_student_safe('MAGAR');
CALL sp_find_student_safe('');
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');
CALL sp_find_student_unsafe('x%'' OR ''1''=''1'' -- ');

-- Section 11: indexes and query plans.
-- What it does: lists indexes on the main tables and runs EXPLAIN ANALYZE for a typical
-- application lookup. The seed table is small, so the full before/after proof is in
-- evidence/index_bench_results.md and experiments/index_bench/run_index_bench.py.
-- When the teacher asks: "show your indexes", "how do you solve an SQL index problem?",
-- "before and after indexing?"
SHOW INDEX FROM application;
SHOW INDEX FROM student;
SHOW INDEX FROM review_assignment;

EXPLAIN ANALYZE
SELECT application_id, student_id, submitted_at
FROM application
WHERE cycle_id = 3 AND status = 'under_review'
ORDER BY submitted_at DESC
LIMIT 20;

-- Section 12: backup dump and recovery.
-- What it does: shows the binary logging settings, current binary log position and table
-- storage engines, then the commands used for the dump and point-in-time restore are listed
-- in the comments below.
-- When the teacher asks: "show me your SQL dump", "how do you recover the database?",
-- "where are your recovery files?", "is binary logging enabled?"
-- Files: evidence/backup_full.sql (full dump), evidence/recovery_demo.log (captured output),
--   experiments/recovery/run_recovery.py (executed demo), 11_recovery_demo.sql (runbook).
-- Live demo (about 10 seconds, drops and restores scholarship_db, cleans up afterwards):
--   python experiments\recovery\run_recovery.py
-- Manual backup command:
--   mysqldump -u root -p --single-transaction --routines --triggers --events ^
--       --databases scholarship_db > evidence/backup_full.sql
-- Manual restore command:
--   mysql -u root -p < evidence/backup_full.sql
-- Point-in-time recovery replays binary log events from P0 (taken before the backup) to P1
-- (taken before the failure) with mysqlbinlog, restoring committed changes made after the dump.
SHOW VARIABLES WHERE Variable_name IN (
  'log_bin', 'binlog_format', 'innodb_flush_log_at_trx_commit', 'datadir'
);
SHOW MASTER STATUS;
SELECT table_name, engine, table_rows
FROM information_schema.tables
WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
ORDER BY table_name;

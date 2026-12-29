-- Teacher demo queries for scholarship_db.
-- Run as root in MySQL Workbench, or from a terminal with:
-- mysql -u root -p --table scholarship_db < sql/13_teacher_demo.sql
-- All statements are read-only or wrapped in START TRANSACTION ... ROLLBACK.

USE scholarship_db;

-- 1. Show the data in the database, not only in the website.
SELECT 'student' AS table_name, COUNT(*) AS rows_count FROM student
UNION ALL SELECT 'student_term_record', COUNT(*) FROM student_term_record
UNION ALL SELECT 'application', COUNT(*) FROM application
UNION ALL SELECT 'application_document', COUNT(*) FROM application_document
UNION ALL SELECT 'review_assignment', COUNT(*) FROM review_assignment
UNION ALL SELECT 'review', COUNT(*) FROM review
UNION ALL SELECT 'review_score', COUNT(*) FROM review_score
UNION ALL SELECT 'award', COUNT(*) FROM award
UNION ALL SELECT 'disbursement', COUNT(*) FROM disbursement;

SELECT student_id, full_name, email, dept_id, enrollment_year, status
FROM student ORDER BY student_id LIMIT 5;

SELECT s.student_id, s.full_name, r.term_id, r.gpa, r.credits_attempted, r.credits_earned
FROM student s JOIN student_term_record r ON r.student_id = s.student_id
WHERE s.student_id = '20243120001' ORDER BY r.term_id;

-- 2. Available scholarships and cycles.
SELECT cycle_id, scholarship_code, scholarship_name, category_name, term_name,
       quota, award_amount, open_date, deadline
FROM v_open_cycles ORDER BY deadline;

SELECT sc.scholarship_id, sc.scholarship_code, sc.scholarship_name, sc.sponsor,
       c.cycle_id, c.status, t.term_name, c.quota, c.award_amount, c.deadline
FROM scholarship sc
JOIN scholarship_cycle c ON c.scholarship_id = sc.scholarship_id
JOIN academic_term t ON t.term_id = c.term_id
ORDER BY c.cycle_id DESC;

-- A query that returns no rows is still valid; this shows statuses not present in the seed.
SELECT application_id, student_id, status
FROM application WHERE status = 'withdrawn';

-- 3. Ranking of applications and the weighted final score.
SELECT cycle_id, rank_no, application_id, student_id, student_name,
       review_count, final_score
FROM v_cycle_ranking WHERE cycle_id = 9 ORDER BY rank_no;

SELECT application_id, review_count, final_score
FROM v_application_score
WHERE application_id IN (42, 43, 44, 45, 46, 47)
ORDER BY final_score DESC;

SELECT fn_application_score(46) AS application_46_final_score;

-- 4. Payments and balance for one student (Magar Krishna, 20243120001).
SELECT award_id, scholarship_name, term_name, rank_no, amount,
       paid_total, committed_total, remaining_amount, status
FROM v_finance_awards
WHERE student_id = '20243120001' ORDER BY award_id;

SELECT d.disbursement_id, f.scholarship_name, d.installment_no, d.amount,
       d.method, d.reference_no, d.paid_date, d.status
FROM disbursement d JOIN v_finance_awards f ON f.award_id = d.award_id
WHERE f.student_id = '20243120001' ORDER BY d.disbursement_id;

SELECT aw.award_id, s.full_name, aw.amount,
       COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS committed,
       aw.amount - COALESCE(SUM(CASE WHEN d.status IN ('paid', 'scheduled') THEN d.amount ELSE 0 END), 0) AS balance
FROM award aw
JOIN application a ON a.application_id = aw.application_id
JOIN student s ON s.student_id = a.student_id
LEFT JOIN disbursement d ON d.award_id = aw.award_id
WHERE aw.award_id = 21
GROUP BY aw.award_id, s.full_name, aw.amount;

-- 5. Coordinator / committee role and permissions.
SHOW GRANTS FOR 'com_wang'@'localhost';
SHOW GRANTS FOR 's20243120001'@'localhost';
SHOW GRANTS FOR 'rev_li'@'localhost';

SELECT status, COUNT(*) AS applications FROM application GROUP BY status ORDER BY status;
SELECT COUNT(*) AS application_summary_rows FROM v_application_summary;
SELECT COUNT(*) AS eligible_students_cycle_11 FROM v_cycle_eligibility WHERE cycle_id = 11;

-- 6. Stored routines and triggers.
SHOW PROCEDURE STATUS WHERE Db = 'scholarship_db';
SHOW FUNCTION STATUS WHERE Db = 'scholarship_db';
SHOW TRIGGERS FROM scholarship_db;

-- 7. Rollback, status-log trigger and audit trigger (all changes are rolled back).
START TRANSACTION;
SELECT default_amount AS before_update FROM scholarship_category WHERE category_id = 1;
UPDATE scholarship_category SET default_amount = 9999.00 WHERE category_id = 1;
SELECT default_amount AS inside_transaction FROM scholarship_category WHERE category_id = 1;
ROLLBACK;
SELECT default_amount AS after_rollback FROM scholarship_category WHERE category_id = 1;

START TRANSACTION;
UPDATE application SET status = 'shortlisted' WHERE application_id = 52;
SELECT old_status, new_status, changed_by, note
FROM application_status_log WHERE application_id = 52 ORDER BY log_id DESC LIMIT 1;
ROLLBACK;

START TRANSACTION;
UPDATE award SET status = 'pending' WHERE award_id = 1;
SELECT table_name, record_pk, action,
       JSON_EXTRACT(old_value, '$.status') AS old_status,
       JSON_EXTRACT(new_value, '$.status') AS new_status,
       changed_by
FROM audit_log ORDER BY log_id DESC LIMIT 1;
ROLLBACK;

-- 8. Foreign key rules and an ON DELETE CASCADE demonstration (rolled back).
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

-- Error demos to run separately in Workbench:
-- Deleting a student is blocked by foreign keys (ERROR 1451).
-- START TRANSACTION;
-- DELETE FROM student WHERE student_id = '20243120001';
-- ROLLBACK;
--
-- The score trigger rejects values above the criterion maximum (ERROR 1644).
-- UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;

-- 9. Constraints, triggers and password storage.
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

-- 10. SQL injection demonstration.
CALL sp_find_student_safe('MAGAR');
CALL sp_find_student_safe('');
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');
CALL sp_find_student_unsafe('x%'' OR ''1''=''1'' -- ');

-- 11. Indexes and query plan.
SHOW INDEX FROM application;
SHOW INDEX FROM student;
SHOW INDEX FROM review_assignment;

EXPLAIN ANALYZE
SELECT application_id, student_id, submitted_at
FROM application
WHERE cycle_id = 3 AND status = 'under_review'
ORDER BY submitted_at DESC
LIMIT 20;

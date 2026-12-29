-- File    : 12_demo_showcase.sql
-- Purpose : Safe live demo script for MySQL Workbench.
-- When to run: during the demo after connecting to MySQL as root and selecting scholarship_db.
--   Run the whole file with "Execute SQL Script", or run one section at a time with Ctrl+Enter.
-- What it does: shows schema and row counts, normalization, derived values, transactions,
--   triggers, the finance view and indexes. All changes are rolled back, so data is unchanged.
-- For question-by-question queries, use 13_teacher_demo.sql.

USE scholarship_db;

-- Section A: database contents.
-- What it does: lists all tables, counts database objects and seed rows, and lists every trigger.
-- When the teacher asks: "show me your database/tables", "how many records do you have?",
-- "what triggers do you have?" Run this first; everything here is read-only.
SHOW TABLES;

SELECT 'base tables' AS item, COUNT(*) AS value
  FROM information_schema.tables
 WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'views', COUNT(*) FROM information_schema.views WHERE table_schema = 'scholarship_db'
UNION ALL
SELECT 'triggers', COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'scholarship_db'
UNION ALL
SELECT 'procedures + functions', COUNT(*) FROM information_schema.routines WHERE routine_schema = 'scholarship_db'
UNION ALL
SELECT 'students', COUNT(*) FROM student
UNION ALL
SELECT 'term records', COUNT(*) FROM student_term_record
UNION ALL
SELECT 'applications', COUNT(*) FROM application
UNION ALL
SELECT 'review assignments', COUNT(*) FROM review_assignment
UNION ALL
SELECT 'reviews', COUNT(*) FROM review
UNION ALL
SELECT 'review scores', COUNT(*) FROM review_score
UNION ALL
SELECT 'awards', COUNT(*) FROM award
UNION ALL
SELECT 'disbursements', COUNT(*) FROM disbursement;

SELECT trigger_name, action_timing, event_manipulation, event_object_table
  FROM information_schema.triggers
 WHERE trigger_schema = 'scholarship_db'
 ORDER BY trigger_name;

-- Section B: normalization and derived values.
-- What it does: shows one row per rubric criterion and one row per score per review,
--   demonstrating 1NF (no repeating criterion1, criterion2 or score1, score2 columns).
-- When the teacher asks: "show me 1NF", "where are your criteria/scores stored?"
SELECT * FROM cycle_criterion WHERE cycle_id = 9;
SELECT rs.review_id, rs.criterion_id, rs.score
  FROM review_score rs JOIN review r ON r.review_id = rs.review_id
  JOIN review_assignment ra ON ra.assignment_id = r.assignment_id
 WHERE ra.application_id = 42
 ORDER BY rs.criterion_id;

-- What it does: calculates cumulative GPA and earned credits from term records
--   instead of storing them in the student table.
-- When the teacher asks: "how do you calculate GPA?", "what is a derived attribute?"
SELECT s.student_id, s.full_name, g.cgpa, g.credits_earned
  FROM v_student_gpa g JOIN student s ON s.student_id = g.student_id
 WHERE s.student_id IN ('20243120001', '20243120018', '20243120026');

-- What it does: shows the weighted final score and dense rank of the six reviewed
--   candidates in cycle 9.
-- When the teacher asks: "show the ranking query", "how is the final score calculated?"
SELECT cycle_id, rank_no, application_id, student_id, student_name, review_count, final_score
  FROM v_cycle_ranking
 WHERE cycle_id = 9
 ORDER BY rank_no;

-- What it does: explains application 43. It has two reviews, but one reviewer is from
--   the same department, so the conflict flag excludes that review. The score is 92.80
--   from one valid review instead of 92.00 from both.
-- When the teacher asks: "why is the score different?", "show the conflict-of-interest rule."
SELECT ra.assignment_id,
       rv.full_name AS reviewer_name, rd.dept_name AS reviewer_dept,
       s.full_name AS student_name,   sd.dept_name AS student_dept,
       ra.status AS assignment_status, ra.conflict_flag
  FROM review_assignment ra
  JOIN reviewer rv ON rv.reviewer_id = ra.reviewer_id
  JOIN department rd ON rd.dept_id = rv.dept_id
  JOIN application a ON a.application_id = ra.application_id
  JOIN student s ON s.student_id = a.student_id
  JOIN department sd ON sd.dept_id = s.dept_id
 WHERE ra.application_id = 43;

-- Section C: transactions and triggers.
-- Every update below is inside START TRANSACTION ... ROLLBACK, so nothing remains changed.
-- What it does (C1): shows the value before, inside and after a rolled-back transaction.
-- When the teacher asks: "show ACID / rollback / atomicity", "what happens if a transaction fails?"
START TRANSACTION;
SELECT default_amount AS before_update
  FROM scholarship_category WHERE category_id = 1;
UPDATE scholarship_category SET default_amount = 9999.00 WHERE category_id = 1;
SELECT default_amount AS inside_transaction
  FROM scholarship_category WHERE category_id = 1;
ROLLBACK;
SELECT default_amount AS after_rollback
  FROM scholarship_category WHERE category_id = 1;

-- What it does (C2): changes an application status inside a transaction. The AFTER UPDATE
--   trigger trg_application_after_update writes a history row; ROLLBACK removes both changes.
-- When the teacher asks: "demo a trigger", "how do you track status history?"
START TRANSACTION;
UPDATE application SET status = 'shortlisted' WHERE application_id = 52;
SELECT old_status, new_status, changed_by, note
  FROM application_status_log
 WHERE application_id = 52
 ORDER BY log_id DESC
 LIMIT 1;
ROLLBACK;

-- What it does (C3): changes an award status inside a transaction. The audit trigger writes
--   old and new values as JSON into audit_log; ROLLBACK removes the update and the audit row.
-- When the teacher asks: "show an audit trigger", "how do you record changes to awards?"
START TRANSACTION;
UPDATE award SET status = 'pending' WHERE award_id = 1;
SELECT table_name, record_pk, action,
       JSON_EXTRACT(old_value, '$.status') AS old_status,
       JSON_EXTRACT(new_value, '$.status') AS new_status,
       changed_by
  FROM audit_log
 ORDER BY log_id DESC
 LIMIT 1;
ROLLBACK;

-- Section D: finance view.
-- What it does: shows award amount, paid total, committed total and remaining balance for
--   cycle 7 from v_finance_awards. The remaining balance is calculated, not stored.
-- When the teacher asks: "show payments", "how do you calculate the balance?"
SELECT award_id, student_name, scholarship_name, term_name, amount,
       paid_total, committed_total, remaining_amount, status
  FROM v_finance_awards
 WHERE cycle_id = 7
 ORDER BY rank_no;

-- Section E: indexes and query plan.
-- What it does: lists the secondary indexes on the main tables and runs EXPLAIN ANALYZE on
--   a typical application lookup. The seed tables are small, so the optimizer may still scan
--   them; the full 32,000-application before/after benchmark is in evidence/index_bench_results.md.
-- When the teacher asks: "show your indexes", "how do you optimize queries?"
SHOW INDEX FROM application;
SHOW INDEX FROM student;
SHOW INDEX FROM review_assignment;
SHOW INDEX FROM application_document;

EXPLAIN ANALYZE
SELECT application_id, student_id, submitted_at
  FROM application
 WHERE cycle_id = 3 AND status = 'under_review'
 ORDER BY submitted_at DESC
 LIMIT 20;

-- Role demo: root DBA.
-- Connection: Workbench connection "Local instance MySQL80" (root), default schema scholarship_db.
-- What it shows: root can inspect every account and grant, check binary logging settings and
-- run DBA-level demos that normal roles cannot.
-- This file is read-only; the delete-student error demo at the bottom is commented out.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the demo accounts and authentication plugins (hashes are not displayed).
SELECT user, host, plugin
FROM mysql.user
WHERE user IN ('s20243120001', 's20243120018', 'rev_li', 'com_wang', 'fin_zhao', 'admin_app')
ORDER BY user;

-- Compare the grants of the main demo accounts.
SHOW GRANTS FOR 's20243120001'@'localhost';
SHOW GRANTS FOR 'rev_li'@'localhost';
SHOW GRANTS FOR 'com_wang'@'localhost';
SHOW GRANTS FOR 'fin_zhao'@'localhost';
SHOW GRANTS FOR 'admin_app'@'localhost';

-- Database object counts.
SELECT 'base tables' AS object_name, COUNT(*) AS count_value
FROM information_schema.tables
WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'views', COUNT(*) FROM information_schema.views WHERE table_schema = 'scholarship_db'
UNION ALL
SELECT 'triggers', COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'scholarship_db'
UNION ALL
SELECT 'routines', COUNT(*) FROM information_schema.routines WHERE routine_schema = 'scholarship_db';

-- Recovery and durability settings used in the recovery demo.
SHOW VARIABLES WHERE Variable_name IN ('log_bin', 'binlog_format', 'datadir');
SHOW MASTER STATUS;

-- Error demo to run separately when the teacher asks what happens if a student is deleted.
-- The foreign keys from app_account, application and student_term_record block the delete.
-- Expected error: 1451 Cannot delete or update a parent row: a foreign key constraint fails.
-- START TRANSACTION;
-- DELETE FROM student WHERE student_id = '20243120001';
-- ROLLBACK;

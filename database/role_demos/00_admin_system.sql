-- Role demo: Admin - System Administrator (admin_app).
-- Connection: Workbench connection "Admin - System", default schema scholarship_db.
-- What it shows: admin_app has full privileges inside scholarship_db (not global server
-- administration), can inspect all tables, and can run the DBA-only unsafe injection demo.
-- Run the allowed queries first; run the guard demo one line at a time.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the grants for this admin account.
SHOW GRANTS FOR CURRENT_USER();

-- Full read access inside scholarship_db.
SHOW TABLES;

SELECT COUNT(*) AS students FROM student;
SELECT COUNT(*) AS applications FROM application;
SELECT COUNT(*) AS reviews FROM review;
SELECT COUNT(*) AS awards FROM award;

-- Admin can inspect all triggers and routines.
SHOW TRIGGERS FROM scholarship_db;
SHOW PROCEDURE STATUS WHERE Db = 'scholarship_db';

-- Safe search procedure returns no rows for the injection payload.
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');

-- DBA-only demo: the unsafe procedure leaks all 80 student contact rows when called by admin.
-- Never grant this procedure to a student or other application role.
CALL sp_find_student_unsafe('x%'' OR ''1''=''1'' -- ');

-- Safe validation demo: cycle 12 is a draft, so allocation is rejected and nothing changes.
-- Expected error: 1644 Cycle is not ready for award allocation.
CALL sp_allocate_scholarships(12, @awarded_count);

-- Note: admin_app has ALL PRIVILEGES on scholarship_db.* only. Global server tasks such as
-- managing MySQL users or binary logs are done with the root account instead.

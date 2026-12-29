-- Role demo: Finance - Ms. Zhao (fin_zhao).
-- Connection: Workbench connection "Finance - Ms. Zhao", default schema scholarship_db.
-- What it shows: finance can read awards and disbursements, call the payment procedure,
-- and is blocked from student, application and base award tables. Payment guard errors are
-- also demonstrated without changing data.
-- Run the allowed queries first; run the permission checks one line at a time.

USE scholarship_db;

-- Confirm which MySQL account is active.
SELECT CURRENT_USER() AS active_account;

-- Show the grants for this finance account.
SHOW GRANTS FOR CURRENT_USER();

-- Read the finance summary view.
SELECT COUNT(*) AS award_rows,
       COALESCE(SUM(amount), 0) AS total_awarded,
       COALESCE(SUM(paid_total), 0) AS total_paid,
       COALESCE(SUM(remaining_amount), 0) AS total_remaining
FROM v_finance_awards;

-- Show awards that still have an outstanding balance.
SELECT award_id, student_name, scholarship_name, term_name, amount,
       paid_total, remaining_amount, status
FROM v_finance_awards
WHERE remaining_amount > 0
ORDER BY award_id;

-- Read all disbursement rows (allowed for finance).
SELECT COUNT(*) AS disbursement_rows FROM disbursement;

SELECT disbursement_id, award_id, installment_no, amount, method, reference_no, paid_date, status
FROM disbursement ORDER BY disbursement_id DESC LIMIT 5;

-- Permission checks: these are expected to fail with a red error.
-- Run them one at a time in Workbench so the rest of the script is not skipped.

-- Expected error: 1142 SELECT command denied for table student.
SELECT COUNT(*) FROM student;

-- Expected error: 1142 SELECT command denied for table application.
SELECT COUNT(*) FROM application;

-- Expected error: 1142 SELECT command denied for table award.
SELECT COUNT(*) FROM award;

-- Safe guard demos for the payment procedure: both fail and change nothing.
-- Expected error: 1644 Disbursement exceeds the remaining award balance.
-- Award 21 has only 1500.00 remaining.
CALL sp_disburse_award(21, 2000.00, 'bank_transfer', 'REF-DEMO-OVER', @disbursement_id);

-- Expected error: 1644 Only an approved award can be disbursed.
-- Award 25 is still pending.
CALL sp_disburse_award(25, 100.00, 'cash', 'REF-DEMO-PENDING', @disbursement_id);

-- Optional: paying the remaining 1500.00 on award 21 changes data and closes the award.
-- To try it, uncomment these lines and rebuild with database/run_all.ps1 afterwards.
-- CALL sp_disburse_award(21, 1500.00, 'bank_transfer', 'REF-DEMO-0001', @disbursement_id);
-- SELECT @disbursement_id AS new_disbursement_id;

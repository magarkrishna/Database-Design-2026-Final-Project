# Demo & Workbench Guide

How to open the project in MySQL Workbench and what to show when the teacher asks.

---

## 1. Open the database in MySQL Workbench

1. Open **MySQL Workbench**.
2. Click the local MySQL connection (`MySQL80` / Local instance) — user `root`, password is your MySQL root password.
   - No connection listed? Click **`+`** next to MySQL Connections:
     - Connection Name: `Scholarship DB (root)`
     - Hostname: `127.0.0.1`, Port: `3306`, Username: `root`
     - **Store in Vault…** → enter password → **Test Connection** → OK.
3. Once connected, open a query tab (`File → New Query Tab`, `Ctrl+T`).
4. In the toolbar just above the editor, set the **Schema** dropdown to **`scholarship_db`**.
   - If you don't see it: left panel **Schemas** → right-click → **Refresh All** → expand `scholarship_db`
     (Tables, Views, Stored Procedures, Functions are all there).
5. New Query Tab → paste/run `USE scholarship_db;` if you prefer typing it.

> The database is already built (and `run_all.ps1` can rebuild it any time). You do **not** need
> Workbench to run the build to demo it.

### If you want to rebuild from Workbench (optional)

`01_schema.sql` drops and recreates `scholarship_db`, so **only do this when you are ready to reset**.
Easier: in PowerShell in the project folder:

```powershell
$env:MYSQL_PWD = "<root password>"
.\run_all.ps1
```

Or via Workbench: `File → Open SQL Script` → `sql/01_schema.sql` → click the **lightning bolt
(Execute SQL Script)** button; repeat in order `02`, `03`, `04`, `05`, `06`, `07`, `08`, `09`
(scripts with `DELIMITER $$` must be run with *Execute SQL Script*, not statement-by-statement).
Then refresh Schemas. Afterwards run `sql/99_verify.sql` to confirm counts.

---

## 2. Run the demo scripts (safe demo files)

- **`sql/12_demo_showcase.sql`** is the general showcase: schema counts, normalization, rollback, triggers, finance view and indexes.
- **`sql/13_teacher_demo.sql`** is a read-only question bank for the teacher's common questions: data counts, available scholarships, ranking, final score, payments, balance, permissions, password storage, cascade rules, SQL injection and `EXPLAIN ANALYZE`.

Open either file in Workbench (`File → Open SQL Script`).

- Run everything: click **Execute SQL Script** (lightning icon).
- Or better for presenting: select one section at a time and press **`Ctrl+Enter`** (Execute
  Selection / Current Statement). Multiple result grids appear in tabs at the bottom.

The showcase script is **safe**: all `UPDATE` experiments are wrapped in
`START TRANSACTION … ROLLBACK`, so it leaves the data unchanged. It contains:

| Section | Shows |
|---|---|
| A | 20 tables, 12 views, 14 triggers, 8 routines, row counts (50+ rows per major table) |
| B | Normalization (one row per criterion/score), derived GPA, weighted ranking, conflict-of-interest exclusion |
| C | `ROLLBACK` demo, status-log trigger, JSON audit trigger |
| D | Finance view: award amount, paid, remaining balance |
| E | Indexes + `EXPLAIN ANALYZE` |

### Workbench settings worth knowing
- **Expected red errors**: a red error message is sometimes the right answer (e.g. permission
  denied, duplicate rejected). Look at the *Action Output* panel at the bottom.
- **Safe Updates** may block `UPDATE`/`DELETE` without a key column in `WHERE` — our demo
  statements use primary keys, so it works as-is. If you need to disable it:
  `Edit → Preferences → SQL Editor → uncheck "Safe Updates"`, then reconnect.
- **Autocommit** is ON by default; explicit `START TRANSACTION` / `ROLLBACK` in the showcase
  works regardless.
- **Refresh schema** after any rebuild: right-click Schemas → Refresh All.

---

## 3. "Show me something" — quick answers by topic

| If the teacher asks… | Do this | Say this |
|---|---|---|
| **ER / database design** | Workbench menu **Database → Reverse Engineer** (`Ctrl+R`) → select `scholarship_db` → tick all tables → Execute → EER diagram opens. Export with `File → Export → Export as PNG`. Or expand Tables in the sidebar. | 20 tables in 5 groups; 7 reference, 3 people, 6 application flow, 2 money, 2 audit/access. |
| **Normalization / BCNF** | Showcase **Section B**; or run `SELECT * FROM cycle_criterion WHERE cycle_id=9;` and `SELECT * FROM review_score LIMIT 10;` | Repeating columns (`criterion1..3`, `score1..3`) removed with child tables; derived GPA/score never stored; `department → faculty` and `category → default_amount` split into own tables. |
| **A transaction / ACID** | Showcase **Section C1**: value is 3000 → `UPDATE` → shows 9999 inside transaction → `ROLLBACK` → 3000 again. | Atomicity + undo log: uncommitted change is undone. |
| **A trigger** | Showcase **Section C2** (status log row appears) and **C3** (audit JSON row); or `SHOW CREATE TRIGGER trg_award_after_insert;` | 14 triggers: status history, derived conflict flag, reviewer ownership, score/amount/quota guards, audit trail. |
| **Constraint rejecting bad data** | In a query tab run: `UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;` → red `ERROR 1644: Score is outside the allowed range…` (max 100). Data unchanged. | Trigger validates score against `cycle_criterion.max_score`. |
| **Stored procedure** | `SHOW CREATE PROCEDURE sp_allocate_scholarships;` or look in Navigator → Stored Procedures. For a guard test: `CALL sp_allocate_scholarships(12, @n);` → red error "not ready for award allocation" (cycle 12 is draft). | 3 business procedures: submit, allocate, disburse. **Do not** call allocation on cycle 9 during the demo without resetting (it would award 3 students). |
| **A SQL query** | Open `sql/10_analytical_queries.sql`, select Q1 or Q4, `Ctrl+Enter`. Fallback: open `evidence/queries_output.txt`. | 10 queries using CTE, `DENSE_RANK`, `WITH ROLLUP`, `GROUP_CONCAT`, window `AVG`, anti-join. |
| **Concurrency / over-award / isolation** | In PowerShell: `python experiments\concurrency\run_concurrency.py` (~35 s) then open `evidence/concurrency_demo.log`. | T1: `ERROR 1062` duplicate key saved the race. T2: naive **6 awards / 30000** vs fixed **3 / 15000**. T3: RC sees changes/phantoms; RR doesn't; SERIALIZABLE gives `ERROR 1205`. |
| **Security / roles** | `SHOW GRANTS FOR 's20243120001'@'localhost';` and `SHOW GRANTS FOR 'rev_li'@'localhost';`. Then use the **student / reviewer connections** (below). | 5 roles, least privilege; views filter by `USER()` because MySQL has no native RLS; base tables denied; reviewer INSERTs are limited to own assignments by triggers; `conflict_flag` is derived by trigger. |
| **SQL injection** | In the **student connection** run the safe `CALL`s below; then run the unsafe payload in your **root/admin** tab. | Safe proc = 1 non-PII row for `'MAGAR'`, 0 rows for empty/short input or payload; student calling unsafe proc → `execute command denied`; as root/admin, unsafe leaks all 80 emails/phones. |
| **Indexing / optimization** | Open `evidence/index_bench_results.md` (headline table). In Workbench: Showcase **Section E** or `SHOW INDEX FROM application;`. | BQ1 9.66 → 0.16 ms (59×), BQ2 14.70 → 0.31 ms (48×), BQ4 139 → 32.4 ms (4.3×); two candidate indexes rejected because measured no gain. |
| **Recovery** | Open `evidence/recovery_demo.log`. Optional live: `python experiments\recovery\run_recovery.py` (~10 s; it drops and then restores `scholarship_db`, cleaning up after itself). | R1: killing a session with an open transaction rolls back via undo log. R2: full backup + binlog replay P0→P1 recovers committed changes after `DROP DATABASE`. |
| **Enough sample data?** | Showcase **Section A** counts. | 80 students, 320 term records, 53 applications, 102 assignments, 99 reviews, 198 scores, 25 awards, 43 disbursements. |
| **What did the app do?** | Be honest: the brief marks the application layer optional; the project is a complete database layer — procedures, triggers, views, roles — and injection is demonstrated at the procedure/CLI level. | — |

---

## 4. Student / reviewer / finance connections in Workbench

Ready-made scripts for every demo person are in `role_demos/` (`00_admin_system.sql`,
`01_student_krishna.sql`, `02_student_sangam.sql`, `03_reviewer_dr_li.sql`,
`04_committee_prof_wang.sql`, `05_finance_ms_zhao.sql`, `06_root_dba.sql`). Connect with the
matching account below, open that file and run the statements. Allowed queries come first;
the "Permission checks" at the bottom are expected to fail with a red error.

The restricted views filter rows by the **MySQL login**, so to see row-level security you must
connect as that user (root sees everything).

1. In Workbench click **`+`** (MySQL Connections):
   - Connection Name: `Student - Krishna`
   - Hostname `127.0.0.1`, Port `3306`, Username **`s20243120001`**, Password **`Student@123`**
   - Default Schema: `scholarship_db`
   - **Test Connection** → OK → open it.
2. In the new connection's query tab:

```sql
-- works: only Krishna's 4 applications (ids 1, 16, 27, 46)
SELECT * FROM v_student_own_applications;

-- works: own documents only
SELECT * FROM v_student_own_documents;

-- works: the one open cycle
SELECT * FROM v_open_cycles;

-- DENIED (red error 1142): base tables are not granted
SELECT * FROM student;
SELECT * FROM application;

-- SQL injection demo (payload = x%' OR '1'='1' -- )
CALL sp_find_student_safe('MAGAR');                         -- 1 row: id, name, dept_id (no email/phone)
CALL sp_find_student_safe('');                              -- 0 rows (empty/short input ignored)
CALL sp_find_student_safe('x%'' OR ''1''=''1'' -- ');       -- 0 rows (safe)
CALL sp_find_student_unsafe('MAGAR');                       -- ERROR: execute command denied
```

Now switch to the **root / admin_app** query tab (DBA demo only) to show why the unsafe
pattern is dangerous:

```sql
CALL sp_find_student_unsafe('MAGAR');                       -- 1 row (includes email, phone)
CALL sp_find_student_unsafe('x%'' OR ''1''=''1'' -- ');     -- 80 rows LEAKED (unsafe concatenation)
```

Other demo logins (create connections the same way):

| Connection | Username | Password | Try this |
|---|---|---|---|
| Reviewer | `rev_li` | `Reviewer@123` | `SELECT * FROM v_reviewer_assignments;` (own 9 only) and `SELECT * FROM v_reviewer_scores;` (own 18) then `SELECT COUNT(*) FROM review;` → denied; `INSERT INTO review ... assignment 100` → trigger error "only review their own assignments" |
| Committee | `com_wang` | `Committee@123` | `SELECT * FROM v_application_summary;` (53 rows) then `SELECT * FROM student;` → denied; `UPDATE review_assignment SET conflict_flag = 0 WHERE assignment_id = 86;` → denied |
| Finance | `fin_zhao` | `Finance@123` | `SELECT * FROM v_finance_awards;` (25 rows) then `SELECT * FROM student;` → denied |
| Admin | `admin_app` | `Admin@123` | full access inside `scholarship_db` only (can run the DBA-only unsafe injection demo) |

All demo accounts are `@localhost`; avoid typing your `root` password on the projector.

---

## 5. Suggested 10-minute live demo flow

Prepare 4 windows **before** the session:
1. MySQL Workbench — root connection with `sql/12_demo_showcase.sql` open.
2. PowerShell in the project folder with `MYSQL_PWD` already set (run the command once beforehand or keep it ready).
3. `evidence/concurrency_demo.log` and `evidence/index_bench_results.md` open in tabs (fallback if projector/shell fails).
4. `README.md` open at the requirements checklist.

| Time | Show | How |
|---|---|---|
| 0:00–1:00 | Overview + schema + row counts | Workbench Schemas tree + showcase **Section A**. Mention the 20 tables / 50+ rows. |
| 1:00–2:30 | Design: normalization & derived data | Showcase **Section B** (criteria rows, scores rows, GPA function result, ranking of cycle 9). Optionally `Reverse Engineer` EER. Point out the conflict-flagged review excluded from app 43's score. |
| 2:30–4:00 | ACID + triggers | Showcase **Section C1** (`ROLLBACK`), **C2** (status log), **C3** (audit JSON). Then run the one bad-score `UPDATE` to show a trigger rejecting data. |
| 4:00–5:30 | Concurrency race | Run `python experiments\concurrency\run_concurrency.py` (or show log). Highlight **ERROR 1062**, naive **6/30000** vs fixed **3/15000**, then the RC/RR/SERIALIZABLE lines. |
| 5:30–7:00 | Security + injection | Student connection: own-only view → base table denied → safe proc returns 1 non-PII row, 0 for empty/payload → unsafe call denied. Reviewer connection: own views work, base review table denied, foreign INSERT rejected by trigger. Root tab: unsafe proc leaks 80 rows. |
| 7:00–8:00 | Query + optimization | Show 1–2 queries from `10_analytical_queries.sql` (Q1 ranking, Q4 department/term totals) and the benchmark table in `evidence/index_bench_results.md`. |
| 8:00–9:00 | Recovery | Show `evidence/recovery_demo.log` (R1 crash rollback, R2 backup + binlog PITR). Run the recovery script if the teacher wants live proof. |
| 9:00–10:00 | Wrap-up | 49/49 functional checks passed (`evidence/functional_tests.log`), `99_verify.sql` object counts, requirements checklist. |

### Answers to likely questions
- **Why MySQL?** Runs locally on the lab machine; InnoDB gives transactions, row locks, crash recovery and binlog; CHECK constraints and window functions are supported since 8.0.
- **Row-level security?** MySQL has no native RLS; implemented with views that map `USER()` to `app_account`, view-only reads for restricted roles, and BEFORE INSERT/UPDATE triggers for reviewer writes and the derived `conflict_flag`.
- **Can a reviewer write for an assignment that is not theirs?** No. Reviewers have INSERT-only grants on `review` / `review_score`; `trg_review_before_insert` and the score triggers compare the row's reviewer against the caller's `app_account` mapping and reject anything else. They also have no base-table `SELECT` on those tables; own rows are read through `v_reviewer_assignments` / `v_reviewer_scores`.
- **Why is cycle 9's second candidate 92.80 instead of 92?** One of its two reviewers is from the same department; the trigger set `conflict_flag = 1`, and the score view excludes flagged reviews.
- **Why does the project have no UI?** The database is the main deliverable, and the brief marks the application layer optional. We added an optional Flask + MySQL portal in `web/` as an extra demonstration.
- **How do you reset after experiments?** Run `.\run_all.ps1` (rebuilds the seed state).

### Business rules in the database

| Rule | Implementation |
|---|---|
| BR1: a student can apply once per cycle, only while it is open and within the time window, and only if active with enough GPA, credits and allowed family income | `sp_submit_application`, `uq_application_student_cycle`, `fk_application_student`, `fk_application_cycle` |
| BR2: an application can have at most one document of each type; verified or rejected documents need a verifier and timestamp | `uq_app_doc_type`, `chk_app_doc_verified` |
| BR3: a reviewer from the applicant's department is flagged as a conflict and excluded from scoring; reviewers can only score their own assignments | `trg_assignment_before_insert`, `trg_assignment_before_update`, `trg_review_before_insert`, score triggers, `v_application_score` |
| BR4: every score must be between 0 and the criterion maximum and must use a criterion from the application's cycle | `trg_review_score_before_insert`, `trg_review_score_before_update` |
| BR5: an award must belong to its cycle, cannot exceed the cycle award amount, and active awards cannot exceed the quota | `trg_award_before_insert`, `trg_award_before_update`, `sp_allocate_scholarships` |
| BR6: only approved awards can be paid; total paid and scheduled payments cannot exceed the award amount; an award closes when fully paid | `trg_disbursement_before_insert`, `sp_disburse_award` |
| BR7: students and reviewers see only their own rows; the committee manages cycles, criteria and assignments; finance manages payments | `v_student_own_applications`, `v_student_own_documents`, `v_reviewer_assignments`, `v_reviewer_scores`, role grants in `08_security_roles.sql` |

---

## 6. Teacher question quick reference

Use `sql/13_teacher_demo.sql` for the runnable queries. The answers below cover the common questions asked in other groups, adapted to this scholarship project.

| Question | Where to answer | Key point |
|---|---|---|
| Show the data in the code, not the website | `13_teacher_demo.sql` section 1; `04_seed_operational.sql` | Counts and sample rows come from the SQL files/database; the web portal is only an optional extra |
| Can you run some SQL queries? | `10_analytical_queries.sql`, `13_teacher_demo.sql` sections 1-4 | 10 reporting queries plus ad-hoc joins, grouping and subqueries |
| Stored query / stored procedure | `SHOW PROCEDURE STATUS WHERE Db = 'scholarship_db'` (section 6) | 3 business procedures + 3 functions + 2 demo procedures; use `SHOW CREATE PROCEDURE sp_allocate_scholarships` to show the code |
| Show or write a query that returns no rows | `13_teacher_demo.sql` section 2 (`status = 'withdrawn'`) | Returns 0 rows without an error; the query is still valid |
| What is 1NF? | `README.md` section 3; `cycle_criterion` and `review_score` | No repeating groups or multi-valued columns; one row per criterion/score |
| Show the ER diagram and notation | Workbench `Database → Reverse Engineer` | 20 tables in 5 groups; Workbench EER uses crow's-foot (IE) notation |
| Business rule 1 / explain a business rule | Business rules table above | BR1: eligibility and one application per cycle are enforced by `sp_submit_application` and the unique constraint |
| Ranking of applications | `v_cycle_ranking`, Q1, `13_teacher_demo.sql` section 3 | Cycle 9 scores: 95.00, 92.80, 89.00, 86.00, 83.00, 80.00 |
| Final score calculation | `v_application_score`, `fn_application_score`, `13_teacher_demo.sql` section 3 | Weighted average of non-conflicting reviews; application 46 returns 83.00 |
| All available scholarships / courses | `v_open_cycles`, `13_teacher_demo.sql` section 2 | Open cycle 11 is Research Innovation Grant; the other query lists every cycle and programme |
| Payments for a specific student | `13_teacher_demo.sql` section 4 | `v_finance_awards` and `disbursement` for `20243120001` |
| Procedure/function for balance | `v_finance_awards.remaining_amount`, raw sum query in section 4 | `amount - sum(paid/scheduled)`; award 21 has 3,000 - 1,500 = 1,500 remaining |
| Scholarship approval/allocation function | `SHOW CREATE PROCEDURE sp_allocate_scholarships`; `13_teacher_demo.sql` section 6 | Ranks reviewed candidates under the cycle lock and creates awards up to the quota; `CALL sp_allocate_scholarships(9, @n)` changes data, `CALL ...(12, @n)` safely shows the draft-cycle error |
| Coordinator/committee part | `13_teacher_demo.sql` section 5 | `com_wang` has `role_committee`: views, cycle/criteria management, assignments, document verification, allocation procedure |
| Can a student modify/delete data? | `13_teacher_demo.sql` section 5 and the student connection | Students only have views and safe procedures; `DELETE FROM application` gives `ERROR 1142 command denied` |
| Show the password or password table | `13_teacher_demo.sql` section 9 | `app_account` has no password column; MySQL stores hashed authentication in `mysql.user`; never display hashes |
| Delete a student: what happens? | `13_teacher_demo.sql` section 8 | `ERROR 1451` because `app_account`, `application`, `student_term_record` reference `student` with `NO ACTION` |
| Delete cascade and entity integrity | `13_teacher_demo.sql` section 8 | `application_document`, `application_status_log`, `review`, `review_score` cascade; parent rows with children are protected |
| What happens if a table is deleted? | Explain with `REFERENTIAL_CONSTRAINTS` | Dropping a referenced parent table fails while FK constraints exist; don't run `DROP TABLE` during the live demo |
| Triggers and rollback | `12_demo_showcase.sql` section C; `13_teacher_demo.sql` section 7 | Rollback restores data; status-log and award-audit triggers insert history rows inside the transaction |
| Trigger rejecting bad data | Run separately: `UPDATE review_score SET score = 150 WHERE review_id = 1 AND criterion_id = 1;` | `ERROR 1644` from `trg_review_score_before_update`; the row stays 97.00 |
| SQL injection example | `09_injection_demo.sql`, `13_teacher_demo.sql` section 10 | Safe prepared procedure returns 0 rows for the payload; vulnerable procedure leaks 80 rows only for root/admin; students are denied EXECUTE |
| SQL dump / backup / recovery | `13_teacher_demo.sql` section 12, `evidence/backup_full.sql`, `11_recovery_demo.sql`, `evidence/recovery_demo.log` | `SHOW MASTER STATUS` + dump/restore commands; run `experiments/recovery/run_recovery.py` for the live demo; R1 shows rollback after client failure |
| Index performance before/after | `evidence/index_bench_results.md`, `experiments/index_bench/run_index_bench.py`, `13_teacher_demo.sql` section 11 | Run the script for a fresh benchmark; BQ1 9.66 → 0.16 ms, BQ2 14.70 → 0.31 ms, BQ4 139 → 32.4 ms |

---

## 7. If something goes wrong on the spot

- `Can't connect` / password error → check the connection uses `root` and the password; Run `MySQL80` service is running (`services.msc`).
- `SELECT command denied` in Workbench root tab → you're actually on the student connection tab; switch tabs.
- Index or new view not listed → right-click **Schemas → Refresh All**.
- Python command fails (`MYSQL_PWD` not set) → set `$env:MYSQL_PWD = "<root password>"` in that PowerShell window first.
- Concurrency script is slow → it sleeps on purpose (~35 s total). Do not close the window while two sessions are running.
- No time for the live script → open the pre-captured `evidence/concurrency_demo.log`, `evidence/recovery_demo.log`, `evidence/index_bench_results.md`.
- You accidentally ran the allocation on cycle 9 or another write demo → run `.\run_all.ps1` to restore the clean seed state.

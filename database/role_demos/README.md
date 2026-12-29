# Role demo scripts

Each SQL file in this folder is written for one demo account. Connect to MySQL Workbench
with the matching connection, open the file, and run the statements you need.

| File | Workbench connection | Username | Password |
|---|---|---|---|
| `00_admin_system.sql` | Admin - System | `admin_app` | `Admin@123` |
| `01_student_krishna.sql` | Student - Krishna | `s20243120001` | `Student@123` |
| `02_student_sangam.sql` | Student - Sangam | `s20243120018` | `Student@123` |
| `03_reviewer_dr_li.sql` | Reviewer - Dr. Li | `rev_li` | `Reviewer@123` |
| `04_committee_prof_wang.sql` | Committee - Prof. Wang | `com_wang` | `Committee@123` |
| `05_finance_ms_zhao.sql` | Finance - Ms. Zhao | `fin_zhao` | `Finance@123` |
| `06_root_dba.sql` | Local instance MySQL80 (root) | `root` | your root password |

## How to use each file

1. Open Workbench and connect with the account listed for that file (do not use the root tab
   for a student, reviewer, committee or finance demo).
2. Open the SQL file with `File -> Open SQL Script`, or paste its contents into a query tab.
3. Run the allowed queries first. They show what that role can see or do.
4. Statements under "Permission checks" are expected to fail with a red error such as
   `ERROR 1142 command denied`. Run those one at a time so the rest of the file still runs.
5. Optional statements that change data are commented out. If you run one, rebuild the seed
   data afterwards with `database/run_all.ps1`.

The direct table denials and trigger rejections do not change any data. A few procedure calls
are included because they fail safely with a clear validation message.

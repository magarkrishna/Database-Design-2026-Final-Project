-- File    : 11_recovery_demo.sql
-- Purpose : Read-only inspection script and runbook for recovery.
-- When to run: when the teacher asks about recovery, durability, binary logging, backup or
--   point-in-time recovery. Run this file in MySQL Workbench as root; it only reads settings
--   and metadata, so it does not change any data.
-- The full executed recovery demo (client crash rollback, full backup, simulated DROP DATABASE
-- and binary log replay) is experiments/recovery/run_recovery.py, with output in
-- evidence/recovery_demo.log and the dump in evidence/backup_full.sql.

USE scholarship_db;

-- Step 1: durability and binary logging settings.
-- What it does: shows log_bin, binlog_format, InnoDB flush settings, undo tablespaces and datadir.
-- When the teacher asks: "is binary logging enabled?", "which storage engine/settings do you use?"
SHOW VARIABLES WHERE Variable_name IN (
  'log_bin', 'binlog_format', 'innodb_flush_log_at_trx_commit',
  'innodb_undo_tablespaces', 'log_bin_trust_function_creators', 'datadir'
);

-- Step 2: current binary log file and position.
-- What it does: shows the file and position P1 used as the end point for a point-in-time restore.
-- When the teacher asks: "how do you find the binlog position for recovery?"
SHOW MASTER STATUS;

-- Step 3: backup command used for the recovery demo.
-- Run this from a terminal (not in Workbench) when the teacher asks how the backup is made.
-- mysqldump -u root -p --single-transaction --routines --triggers --events ^
--     --databases scholarship_db > evidence/backup_full.sql

-- Step 4: restore and point-in-time recovery commands.
-- What they do:
--   (a) restore the full dump from the backup point P0;
--   (b) replay binary log events from P0 to just before the failure at P1.
-- When the teacher asks: "how do you recover after DROP DATABASE?"
-- (a) mysql -u root -p < evidence/backup_full.sql
-- (b) mysqlbinlog --read-from-remote-server --host=127.0.0.1 --user=root ^
--         --start-position=<P0> --stop-position=<P1> ^
--         --database=scholarship_db <binlog-file> | mysql -u root -p
-- Positions P0 and P1 come from SHOW MASTER STATUS before the backup and before the failure.
-- Uncommitted transactions are never in the binary log; InnoDB rolls them back using the undo
-- log when the client disconnects (covered by R1).

-- Step 5: recovery-related table metadata.
-- What it does: lists every base table with its storage engine and approximate row count.
-- When the teacher asks: "show the tables and storage engine used by the database?"
SELECT table_name, engine, table_rows
  FROM information_schema.tables
 WHERE table_schema = 'scholarship_db' AND table_type = 'BASE TABLE'
 ORDER BY table_name;

# Lecture Notes & Engineering Reflection — INFOMAN1 Week 17

## 1. Release Readiness & Reproducibility Concepts

Packaging a database for final release is very different from keeping tables working on a personal laptop. During normal development, my `webdev2_week8` database accumulated auto-increment counters, session defaults, and `DEFINER='root'@'localhost'` view metadata that worked locally because I logged in as `root`, but would fail if another maintainer or evaluator imported the schema onto a fresh machine.

To make the database release reproducible, the SQL artifacts in `week17/release/` are separated into a strict execution order (`schema.sql` -> `seed.sql` -> `views.sql` -> `access_control.sql`) with no hardcoded `CREATE DATABASE` or `USE` statements. That allows any administrator to create an empty target database name of their choice and install the exact 10 tables (`user_profiles`, `users`, `products`, `customer_orders`, `order_items`, `departments`, `employees`, `students`, `courses`, and `enrollments`) needed for Spring Boot (`spring.jpa.hibernate.ddl-auto=validate`) to start cleanly.

---

## 2. Backup Portability & View `DEFINER` Lessons

During the backup and restore rehearsal using `mysqldump` (MySQL `9.7.2` on port `3307`), two portability flags proved important:
- **`--no-create-db`**: Prevents `mysqldump` from embedding `USE webdev2_week8;` at the top of the dump, ensuring a restore test into `infoman1_week17_restore_check` never overwrites the working database.
- **`--set-gtid-purged=OFF`**: Avoids GTID global-variable errors when restoring a single logical database onto a target instance.

Inspecting the dump before import caught line 352:
```sql
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
```
Because `product_sales_summary` had originally been created with `SQL SECURITY DEFINER`, MySQL tied the view's execution context to `root@localhost`. Rewriting `release/views.sql` to use `SQL SECURITY INVOKER` removed that server-specific dependency so any authorized database maintainer can deploy the views cleanly.

---

## 3. UAT Finding & Root-Cause Analysis (`ERROR 1143`)

While running UAT Scenario 4 against the clean-install database (`infoman1_week17_clean_test`), switching the views to `SQL SECURITY INVOKER` surfaced an immediate privilege error when querying as the read-only reporting user (`webdev2_report`):
```text
ERROR 1143 (42000) at line 1: SELECT command denied to user 'webdev2_report'@'localhost' for column 'product_id' in table 'order_items'
```

- **Why it happened:** Under `SQL SECURITY DEFINER`, MySQL checks permissions against the view creator (`root`), which masked missing table grants. Under `SQL SECURITY INVOKER`, MySQL evaluates privileges using the *caller's* account (`webdev2_report`) across every base table joined inside the view (`products`, `order_items`, `customer_orders`, and `users`).
- **How it was fixed:** Instead of reverting to `DEFINER` or granting write permissions, I updated `release/access_control.sql` to grant read-only `SELECT` on those four reporting base tables to `webdev2_report` while keeping `INSERT`, `UPDATE`, `DELETE`, and all DDL commands revoked. After applying that grant, both `product_sales_summary` and `order_summary_view` executed cleanly under `webdev2_report`.

---

## 4. Separation of Duties & Credential Hygiene

Separating database identities prevents a bug in the web layer or reporting queries from damaging schema structure:
- **`webdev2_app`**: Restricted to `SELECT, INSERT, UPDATE, DELETE`. Verified during UAT that `DROP TABLE order_items;` fails with `ERROR 1142 (42000): DROP command denied`.
- **`webdev2_report`**: Restricted to `SELECT` on the reporting views and base tables.
- **`capstone_backup` / `capstone_restore`**: Isolated operational accounts for logical dumps and new-target restores.
- **No Committed Secrets:** All SQL scripts in Git use `<TARGET_DB>` and `<YOUR_LOCAL_*_PASSWORD>` placeholders, while the Spring Boot application reads `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, and `APP_SEED_*` from local environment variables.
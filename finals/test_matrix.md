# Final Verification & Test Matrix — INFOMAN1 Week 18

- **Student Name:** Kian Estigoy
- **Student ID:** 2511051
- **Database Release Repository:** `https://github.com/kianqtyyy/InfoMan1.git` (`week18/release/`)
- **Application Repository & Branch:** `https://github.com/kianqtyyy/WebDev2.git` (branch `finals`)

---

## 1. Positive & Negative Verification Matrix

| Test ID | Category | Test Case & Action | Expected Result | Observed Result & Evidence |
| :--- | :--- | :--- | :--- | :--- |
| **TC-01** | Schema & Seed | Load `schema.sql`, `seed.sql`, and `views.sql` in order into empty `infoman1_week18_restore_check`. | All 10 tables, PK/FK/UNIQUE constraints, 2 views, and seed rows load with 0 errors. | **PASS** — `users=2`, `products=4`, `customer_orders=3`, `order_items=3` (`evidence/rehearsal_output.txt`). |
| **TC-02** | Constraint (Negative) | Attempt to insert duplicate `sku` (`TEST-LAP-01` / `LAP-1001`) or negative/invalid input via API (`POST /api/products`). | Rejected with `ERROR 1062` in MySQL and `409 Conflict` / `400 Bad Request` in API. | **PASS** — `ERROR 1062: Duplicate entry 'TEST-LAP-01'` (`evidence/verification_output.txt`). |
| **TC-03** | Application CRUD | Create, read, update, and delete unreferenced product as `MANAGER`; create/read/update/delete user profile. | Changes persist across page reloads and match MySQL rows. | **PASS** — Verified in `webdev2` UI and `week16/evidence/uat-03` through `uat-05`. |
| **TC-04** | Delete Policy (Negative) | Attempt to delete a product or user referenced by `customer_orders` / `order_items`. | Blocked by `RESTRICT` FK constraint (`ERROR 1451`); API returns `409 Conflict` with no orphan rows. | **PASS** — `ERROR 1451: Cannot delete or update a parent row` (`evidence/verification_output.txt`). |
| **TC-05** | Joined Views & Refresh | Query `product_sales_summary` and `order_summary_view`, insert an order, and re-query views. | Joined totals (`total_units_sold`, `total_revenue`, `line_total`) reflect updated base rows immediately. | **PASS** — `evidence/rehearsal_output.txt` & `week13/evidence/view_before_after.png`. |
| **TC-06** | Atomic Commit | Submit multi-item order (`POST /api/orders`) with sufficient stock (`stock_quantity >= quantity`). | `customer_orders` header, `order_items` lines, and decremented `products.stock_quantity` commit together. | **PASS** — `Week16MySqlTransactionTests` & `evidence/verification_output.txt`. |
| **TC-07** | Atomic Rollback (Negative) | Submit order where a later item exceeds `stock_quantity` or fails FK/validation mid-transaction. | Entire `@Transactional` method rolls back; 0 partial order rows and unchanged stock. | **PASS** — `rolled_back_order_count = 0` (`evidence/verification_output.txt`). |
| **TC-08** | SQL Savepoints | Run `week18/release/transactions.sql`: deduct Laptop stock (`10 -> 9`), set `SAVEPOINT after_laptop_deduction`, deduct Mouse stock (`25 -> 22`), run `ROLLBACK TO SAVEPOINT`, then full `ROLLBACK`. | `ROLLBACK TO SAVEPOINT` reverts only Mouse (`25`) while keeping Laptop (`9`); full `ROLLBACK` restores both (`10`, `25`). | **PASS** — `evidence/mysql_savepoint_1.png`, `evidence/mysql_savepoint_2.png`. |
| **TC-09** | Runtime Least Privilege | Connect Spring Boot and MySQL CLI as `webdev2_app`; run normal DML (`INSERT`, `SELECT`, `UPDATE`, `DELETE`), then attempt `CREATE TABLE` / `DROP TABLE`. | DML succeeds; DDL is denied with `ERROR 1142 (42000)`. | **PASS** — `evidence/runtime_app_crud_and_ddl_denied.png`. |
| **TC-10** | Read-Only Report & Revoke | Connect as `webdev2_report`; run `SELECT` on views, attempt `INSERT` on `products`, and verify `REVOKE` behavior. | View `SELECT` succeeds; writes fail with `ERROR 1142 (42000)`; revoked access takes effect immediately. | **PASS** — `evidence/report_view_read_and_write_denied.png`, `evidence/revoke_and_restore.png`. |
| **TC-11** | Automated Suite | Execute `./mvnw test` against MySQL test database (`webdev2_week16_test`). | All 13 JUnit 5 & Spring Boot integration tests pass (`Failures: 0, Errors: 0`). | **PASS** — 13/13 tests passed (`BUILD SUCCESS`). |
| **TC-12** | Safe Restore Verification | Export logical backup with `--no-create-db --set-gtid-purged=OFF`, restore into `infoman1_week18_restore_check`, re-apply `views.sql`, and verify row counts + app startup. | Source `webdev2_week8` untouched; restore target row counts match and Spring Boot boots cleanly. | **PASS** — `evidence/rehearsal_output.txt` & `week17/restore_report.md`. |

---

## 2. Executed Evidence Artifacts in `week18/evidence/`

- `rehearsal_output.txt` — Live Week 18 clean-install row counts and `product_sales_summary` / `order_summary_view` output executed as `webdev2_report` on `infoman1_week18_restore_check`.
- `mysql_savepoint_1.png` & `mysql_savepoint_2.png` — MySQL `SAVEPOINT after_laptop_deduction`, partial rollback (`Laptop = 9`, `Mouse = 25`), and full `ROLLBACK` (`Laptop = 10`, `Mouse = 25`).
- `runtime_app_crud_and_ddl_denied.png` — `webdev2_app` allowed DML vs. denied `CREATE TABLE` (`ERROR 1142`).
- `report_view_read_and_write_denied.png` — `webdev2_report` allowed `SELECT` on `product_sales_summary` vs. denied `INSERT` (`ERROR 1142`).
- `revoke_and_restore.png` — `REVOKE` enforcement (`ERROR 1044`) and restored grant check.
- `verification_output.txt` — MySQL constraint, view, transaction rollback, `EXPLAIN`, and `SHOW GRANTS` verification log.
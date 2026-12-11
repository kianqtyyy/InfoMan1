# User Acceptance Testing (UAT) & Clean-Install Verification — INFOMAN1 Week 17

- **Tester:** Student Maintainer (`Declan`)
- **Test Date:** 03/12/2026
- **Test Targets:**
  - Clean-install rehearsal database: `infoman1_week17_clean_test` (built solely from `week17/release/`)
  - Restore rehearsal database: `infoman1_week17_restore_check` (restored from `webdev2_week8`)
- **Runtime Identity Verified:** `'webdev2_app'@'localhost'` (DML-only) and `'webdev2_report'@'localhost'` (read-only reporting)

---

## 1. Acceptance Test Matrix (5 Core Scenarios)

| ID | Scenario Category | Test Action & Input | Expected Outcome | Actual Outcome | Status |
| :--- | :--- | :--- | :--- | :--- | :---: |
| **UAT-01** | **Create & Read (CRUD)** | Installed `release/schema.sql`, `seed.sql`, and `views.sql` into empty `infoman1_week17_clean_test`; started `webdev2` JAR as `webdev2_app` and created/read product `Release Monitor` (`SKU: REL-17-01`, `\$190.00`, stock `8`). | Product inserts cleanly and persists across application restarts; `SELECT` returns accurate row values. | Inserted and retrieved `REL-17-01` (`\$190.00`, stock `8`) via both web UI/API and MySQL query. | **PASS** |
| **UAT-02** | **Update & Persistence** | Logged in as `manager_demo` (`ROLE_MANAGER`) and updated product stock/price; restarted JAR against target database to confirm persistence. | Updated values persist in MySQL and survive full Spring Boot restart. | Updated product record persisted in `products` table after full JVM restart. | **PASS** |
| **UAT-03** | **Deliberate Delete-Policy Behavior** | Executed `DELETE FROM products WHERE id = 1;` (referenced by `order_items`) using `webdev2_app` (and tested `DELETE /api/products/1` in the app). | Foreign key `FKocimc7dtr037rh4ls4l95nlfi` blocks parent deletion to prevent orphaned order lines. | MySQL returned `ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails`; API returned `409 Conflict`. | **PASS** |
| **UAT-04** | **Joined Report / View** | Queried `SELECT * FROM product_sales_summary;` and `SELECT * FROM order_summary_view;` using `webdev2_report`. | Aggregated `total_units_sold` and `total_revenue` match `order_items` (`Laptop`: 3 sold, `\$3600.00`; `Release Monitor`: 2 sold, `\$380.00`). | Initial run hit `ERROR 1143` due to `SQL SECURITY INVOKER` base-table permissions; after granting base-table `SELECT` to `webdev2_report`, both views returned exact expected totals. | **PASS (Fixed)** |
| **UAT-05** | **Atomic Workflow, Rollback & Least Privilege** | (a) Submitted valid order -> committed order + decremented stock; (b) Submitted order exceeding available stock -> rolled back transaction; (c) Executed `DROP TABLE order_items;` as `webdev2_app`. | (a) Stock decrements atomically; (b) Stock remains unchanged with zero orphan `customer_orders` rows; (c) DDL is denied (`ERROR 1142`). | Valid order committed; oversell rejected with `400 Bad Request` and unchanged stock; `DROP TABLE` failed with `ERROR 1142 (42000): DROP command denied to user 'webdev2_app'@'localhost'`. | **PASS** |

---

## 2. Clean-Install Walkthrough Findings & Fixes Applied

During literal execution of the clean-install guide on `infoman1_week17_clean_test`, two concrete configuration issues were caught and resolved in the release bundle:

1. **`SQL SECURITY INVOKER` Base-Table Privilege Gap (`ERROR 1143`):**
   - **What Happened:** After switching `views.sql` from `SQL SECURITY DEFINER` to `SQL SECURITY INVOKER` for cross-server portability, running `SELECT * FROM product_sales_summary` as `webdev2_report` failed with `ERROR 1143 (42000): SELECT command denied to user 'webdev2_report'@'localhost' for column 'product_id' in table 'order_items'`.
   - **Root Cause:** Under `SQL SECURITY INVOKER`, MySQL checks the caller's privileges on every underlying table referenced inside the view (`products`, `order_items`, `customer_orders`, `users`), not just the view object itself.
   - **Fix Applied:** Updated `release/access_control.sql` and `setup.md` to grant read-only `SELECT` on those four base tables to `webdev2_report` while keeping `INSERT`, `UPDATE`, `DELETE`, and all DDL privileges revoked.
2. **Complete JPA Entity Table Coverage in `release/schema.sql`:**
   - **What Happened:** Running the `webdev2` JAR with `spring.jpa.hibernate.ddl-auto=validate` scans all 9 JPA repository interfaces in the shared codebase (`departments`, `employees`, `students`, `courses`, `enrollments` in addition to the 5 core order/inventory tables).
   - **Fix Applied:** Included all 10 JPA-mapped tables in `release/schema.sql` so a clean database installation passes `ddl-auto=validate` on first startup without manual table creation.

---

## 3. Remaining Known Limitations (Honest Scope Classification)

- **Simulated Payment Capture (Scoped Nonessential Enhancement):** Confirming an order sets `status = 'CONFIRMED'` and decrements inventory atomically without integrating an external payment gateway.
- **Local Single-Node Deployment (Scoped Course Requirement):** The release is configured for reproducible local execution on `localhost:3307` and `localhost:8080` rather than public cloud hosting; MySQL is bound locally and never exposed directly to browser clients.
- **Manual Environment Variable Setup (Operational Scope):** Passwords for `webdev2_app`, `webdev2_report`, `manager_demo`, and `reader_demo` must be exported in the local shell prior to startup so zero secrets are stored in Git.
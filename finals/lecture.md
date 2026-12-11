# Final Technical Defense & Engineering Rationale — INFOMAN1 Week 18

- **Student Name:** Kian Estigoy
- **Student ID:** 2511051
- **Database Release Repository:** `https://github.com/kianqtyyy/InfoMan1.git` (`week18/release/`)
- **Application Repository & Branch:** `https://github.com/kianqtyyy/WebDev2.git` (branch `finals`)

---

## 1. Relational Design & Normalization Rationale

### Domain Problem & Core Schema (`week18/release/schema.sql`)
This project implements a small retail inventory and order fulfillment system where managers maintain product stock and customers submit multi-item orders. To keep stock balances accurate and prevent broken order records, `week18/release/schema.sql` organizes the core domain into five InnoDB tables:

1. **`user_profiles` (`id` PK):** Stores optional 1:1 profile fields (`bio`, `phone_number`) separated from authentication credentials.
2. **`users` (`id` PK, `username` UNIQUE, `email` UNIQUE, `profile_id` FK -> `user_profiles.id`):** Stores application accounts, BCrypt password hashes (`password_hash`), and authorization roles (`ROLE_READER`, `ROLE_MANAGER`).
3. **`products` (`id` PK, `sku` UNIQUE):** Stores catalog items (`name`, `category`, `price`, `stock_quantity`). Enforcing `UNIQUE` on `sku` blocks duplicate catalog codes at the database level (`ERROR 1062` when tested with duplicate `TEST-LAP-01` in `evidence/verification_output.txt`).
4. **`customer_orders` (`id` PK, `user_id` FK -> `users.id`):** Stores order headers (`order_date`, `status`) in a 1:N relationship with `users`.
5. **`order_items` (`id` PK, `order_id` FK -> `customer_orders.id`, `product_id` FK -> `products.id`):** Resolves the M:N relationship between `customer_orders` and `products` (`quantity`, historical unit `price`).

*(Note: `schema.sql` also retains the 5 earlier academic/HR reference tables—`departments`, `employees`, `students`, `courses`, and `enrollments`—so all 10 JPA entities in the `webdev2` `finals` branch pass `spring.jpa.hibernate.ddl-auto=validate` on startup.)*

### Functional Dependencies & 3NF Decision
- **Functional Dependencies:**
  - `products`: `id -> sku, name, category, price, stock_quantity` and `sku -> id, name, category, price, stock_quantity`.
  - `order_items`: `id -> order_id, product_id, quantity, price` (and candidate composite `(order_id, product_id) -> quantity, price`).
- **Preventing Anomalies (3NF) & Historical Price Snapshot:**
  - Duplicating `username` or product `name` inside `order_items` would create transitive dependencies (`order_item.id -> order_id -> user_id -> username` and `order_item.id -> product_id -> name`), causing update anomalies whenever a user or product is edited. Keeping those attributes strictly in `users` and `products` satisfies Third Normal Form (3NF).
  - By contrast, `order_items.price` is intentionally stored on each order line rather than looked up dynamically from `products.price`. In business logic, `products.price` represents the *current* catalog price, whereas `order_items.price` records the *unit price at checkout*, preventing future catalog price edits from falsifying past invoices.

### Foreign-Key Deletion Policy (`RESTRICT`)
All domain foreign keys (`customer_orders.user_id`, `order_items.order_id`, `order_items.product_id`) enforce `RESTRICT` (`NO ACTION`). Deleting a product that has already been purchased—or deleting a user with existing orders—would destroy order history and revenue totals. In `evidence/verification_output.txt`, `DELETE FROM products WHERE id = 101` fails in MySQL with `ERROR 1451 (23000): Cannot delete or update a parent row`, which the Spring Boot REST API translates into `409 Conflict`.

---

## 2. SQL View & Report Interpretation

`week18/release/views.sql` defines two reporting views using `SQL SECURITY INVOKER` so queries execute under the caller's own permissions rather than a hardcoded server `DEFINER`:

1. **`product_sales_summary` (Left Join + Aggregation):**
   - Joins `products` (`p`) to `order_items` (`oi`) using `LEFT JOIN` and aggregates `COALESCE(SUM(oi.quantity), 0) AS total_units_sold` and `COALESCE(SUM(oi.quantity * oi.price), 0.00) AS total_revenue`.
   - **Observed Results (`evidence/rehearsal_output.txt`):** `Laptop` (`LAP-1001`) shows `total_units_sold = 3` and `total_revenue = 3600.00` (1 unit from Order #1 + 2 units from Order #2), and `Release Monitor` (`REL-17-01`) shows `2` units / `380.00` revenue. Because `LEFT JOIN` is used instead of `INNER JOIN`, unsold products like `Wireless Gaming Mouse` (`MSE-2001`) and `Mechanical Keyboard` (`KEY-3001`) still appear with `0` units sold and `0.00` revenue so managers can spot idle inventory.
2. **`order_summary_view` (Multi-Table Inner Join):**
   - Joins `customer_orders`, `users`, `order_items`, and `products`, computing `oi.quantity * oi.price AS line_total`.
   - **Observed Results (`evidence/rehearsal_output.txt`):** Order #1 (`capstone_user`, `2026-10-15`) produces `line_total = 1200.00`, Order #2 (`justice_singh`, `2026-11-12`) produces `2400.00`, and Order #3 (`capstone_user`, `2026-12-02`) produces `380.00`. Whenever a new order commits, re-querying either view immediately reflects the updated totals.

---

## 3. ACID Transactions, Concurrency & Savepoints

### Application Transaction Boundary (`OrderService` on `webdev2` `finals`)
Placing an order updates `products.stock_quantity`, inserts a `customer_orders` header, and inserts `order_items` rows. Wrapping `OrderService.placeOrder` in `@Transactional` enforces ACID guarantees:
- **Atomicity & Consistency:** If a multi-item order fails on a later item (for example, requested quantity exceeds `stock_quantity`) after the first item was processed, Spring rolls back the entire database transaction so zero partial order headers or mismatched stock deductions persist (`Week16MySqlTransactionTests` & `week14/evidence/mysql_order_rollback.png`).
- **Isolation & Concurrency Protection:** To prevent two concurrent shoppers from reading the same `stock_quantity` and overselling the last unit (a lost-update race condition), the product query acquires an InnoDB row lock (`SELECT ... FOR UPDATE` / `@Lock(LockModeType.PESSIMISTIC_WRITE)`), serializing competing updates on that product row until `COMMIT` or `ROLLBACK`.
- **Durability:** Once `COMMIT` succeeds, InnoDB flushes the redo log so the confirmed order and updated stock survive application restarts.

### Partial Rollback (`SAVEPOINT`) vs. Full Rollback (`week18/release/transactions.sql`)
In `week18/release/transactions.sql` (verified in `evidence/mysql_savepoint_1.png` and `evidence/mysql_savepoint_2.png`):
1. Inside `START TRANSACTION`, Laptop (`id = 1`) stock is reduced from `10` to `9`, and `SAVEPOINT after_laptop_deduction;` is marked.
2. Next, Wireless Gaming Mouse (`id = 2`) stock is reduced from `25` to `22`.
3. Running `ROLLBACK TO SAVEPOINT after_laptop_deduction;` reverts **only** the Mouse deduction back to `25` while preserving Laptop at `9` inside the active transaction.
4. Running a final `ROLLBACK;` aborts the entire transaction, restoring **both** Laptop (`10`) and Mouse (`25`) to their original values.

---

## 4. Access Control & Safe Recovery Rationale

### Least-Privilege Database Identities (`week18/release/access_control.sql`)
- **`webdev2_app` (Runtime Account):** Granted `SELECT, INSERT, UPDATE, DELETE` only. All DDL commands (`CREATE`, `ALTER`, `DROP`) are blocked (`CREATE TABLE` / `DROP TABLE` fail with `ERROR 1142`, verified in `evidence/runtime_app_crud_and_ddl_denied.png`), and Spring Boot connects with `spring.jpa.hibernate.ddl-auto=validate` so the app never alters tables at runtime.
- **`webdev2_report` (Reporting Account):** Granted `SELECT` only on `product_sales_summary`, `order_summary_view`, and the four underlying reporting tables (`products`, `order_items`, `customer_orders`, `users`). Any write attempt fails with `ERROR 1142` (`evidence/report_view_read_and_write_denied.png`).
- **`capstone_backup` / `capstone_restore`:** Separated operational accounts for logical backups and separate-target restores.

### Portable Backup & Separate-Target Restore (`week18/setup.md`)
Logical dumps use `mysqldump --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF` so exports are consistent InnoDB snapshots without hardcoded `USE webdev2_week8;` or GTID state. Restores always target a newly created empty database (`infoman1_week18_restore_check`) so `webdev2_week8` is never overwritten.

---

## 5. Individual Contribution & Bug Diagnosis

### Individual Contributions
As the sole author (`Kian Estigoy`, `2511051`), I designed the normalized MySQL schema (`schema.sql`), authored the seed, view, savepoint, and privilege SQL scripts (`week18/release/`), built the Spring Boot + vanilla JS application (`webdev2` `finals` branch), and executed the clean-install and restore tests.

### Defect Diagnosis: `ERROR 1143` After Switching Views to `SQL SECURITY INVOKER`
- **Symptom:** During Week 17 clean-install testing, after rewriting `views.sql` from `SQL SECURITY DEFINER` (which embedded `root@localhost`) to `SQL SECURITY INVOKER`, querying `product_sales_summary` as `webdev2_report` failed with:
  ```text
  ERROR 1143 (42000): SELECT command denied to user 'webdev2_report'@'localhost' for column 'product_id' in table 'order_items'
  ```
- **Root Cause:** Under SQL SECURITY DEFINER, MySQL evaluated permissions using root's privileges, hiding the fact that `webdev2_report` only had `SELECT` on the view itself and not on the underlying base tables. Under `SQL SECURITY INVOKER`, MySQL checks the caller's privileges across every referenced base table (`products, order_items, customer_orders, users`).

- **Fix:** I added explicit read-only `GRANT SELECT` statements for those four reporting tables to `webdev2_report` in `week18/release/access_control.sql` while keeping all `DML` (`INSERT, UPDATE, DELETE`) and `DDL` privileges revoked. Re-testing confirmed `webdev2_report` could query both views cleanly (`evidence/rehearsal_output.txt`).
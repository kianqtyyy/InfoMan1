# Release Setup, Configuration & Operations Guide — INFOMAN1 Week 17

This guide documents how to install, configure, verify, back up, and safely restore the **INFOMAN1 / WEBDEV2 Week 17** Inventory & Order Management release on a fresh machine without relying on local laptop state or hardcoded credentials.

---

## 1. Software & Runtime Prerequisites

- **Database Server:** MySQL `8.0+` (verified on MySQL `9.7.2`, listening on port `3307`)
- **Java Runtime / Build Tool:** Java `21` (`21.0.8`) and Maven `3.9+` (or Maven Wrapper `./mvnw` in the `webdev2` repository)
- **Database Release Repository & Folder:** `https://github.com/kianqtyyy/InfoMan1.git` (`week17/release/`)
- **Application Repository & Branch:** `https://github.com/kianqtyyy/WebDev2.git` (branch `week17`)

---

## 2. Maintainer Guide: Clean Database Installation

Follow the exact execution order in `release/execution_order.md` on a newly created empty database:

1. **Create an Empty Target Database (as MySQL admin):**
   ```sql
   CREATE DATABASE IF NOT EXISTS `webdev2_week8`
     CHARACTER SET utf8mb4
     COLLATE utf8mb4_0900_ai_ci;
   ```
2. **Install Schema, Fictional Seed Data & Reporting Views:**
   ```powershell
   cmd /c "mysql -u root -P 3307 -p webdev2_week8 < week17\release\schema.sql"
   cmd /c "mysql -u root -P 3307 -p webdev2_week8 < week17\release\seed.sql"
   cmd /c "mysql -u root -P 3307 -p webdev2_week8 < week17\release\views.sql"
   ```
3. **Provision Sanitized Least-Privilege Identities:**
   Copy `week17/release/access_control.sql` to an untracked local file (e.g., `access_control.local.sql`), replace `<TARGET_DB>` with `webdev2_week8`, and replace `<YOUR_LOCAL_*_PASSWORD>` placeholders with strong local passwords:
   ```powershell
   cmd /c "mysql -u root -P 3307 -p < access_control.local.sql"
   ```
   - `webdev2_app`: Runtime application account (`SELECT, INSERT, UPDATE, DELETE` only; no `CREATE`, `ALTER`, or `DROP`).
   - `webdev2_report`: Read-only reporting account (`SELECT` on views and reporting tables only).
   - `capstone_backup` / `capstone_restore`: Separated backup and restore identities.

---

## 3. Maintainer Guide: Application Configuration & Startup

Do not hardcode credentials in `application.properties` or commit `.env` files. Set these environment variables locally before starting the Spring Boot application:

| Environment Variable | Description | Example Value (Local Only) |
| :--- | :--- | :--- |
| `DB_URL` | JDBC connection URL targeting the target schema | `jdbc:mysql://localhost:3307/webdev2_week8?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true` |
| `DB_USERNAME` | Restricted runtime MySQL username | `webdev2_app` |
| `DB_PASSWORD` | Local password set for `webdev2_app` | `<YOUR_LOCAL_APP_PASSWORD>` |
| `APP_SEED_MANAGER_PASSWORD` | Local password for demo `MANAGER` web user | `<YOUR_LOCAL_MANAGER_PASS>` |
| `APP_SEED_READER_PASSWORD` | Local password for demo `READER` web user | `<YOUR_LOCAL_READER_PASS>` |

### Package & Run Command (from `webdev2` repository root)
```powershell
./mvnw clean package -DskipTests
java -jar target/webdev2-0.0.1-SNAPSHOT.jar
```
- The application listens on `http://localhost:8080`.
- Hibernate runs with `spring.jpa.hibernate.ddl-auto=validate`, confirming that the live schema matches the JPA entity definitions without altering tables at runtime.
- On startup, `DataInitializer` creates or updates the two local demo accounts (`manager_demo` with `ROLE_MANAGER` and `reader_demo` with `ROLE_READER`) using the passwords provided in `APP_SEED_*`.

---

## 4. Smoke-Test Checklist

1. **Web UI & Login:** Open `http://localhost:8080`, sign in with `manager_demo` and your local `APP_SEED_MANAGER_PASSWORD`, and confirm the seeded products (`Laptop`, `Wireless Gaming Mouse`, `Mechanical Keyboard`, `Release Monitor`) load.
2. **Reporting View Verification:**
   ```powershell
   mysql -u webdev2_report -P 3307 -p webdev2_week8 -e "SELECT * FROM product_sales_summary; SELECT * FROM order_summary_view;"
   ```
3. **Least-Privilege Verification (DDL Blocked):**
   ```powershell
   mysql -u webdev2_app -P 3307 -p webdev2_week8 -e "DROP TABLE order_items;"
   ```
   Expected result: `ERROR 1142 (42000): DROP command denied to user 'webdev2_app'@'localhost'`.

---

## 5. Backup & Safe New-Target Restore Workflow

Never overwrite or drop the active working database during backup testing:
1. **Export Logical Backup (No `CREATE DATABASE` / `USE` or GTID state):**
   ```powershell
   mysqldump -u capstone_backup -P 3307 -p --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF webdev2_week8 -r backup.sql
   ```
2. **Inspect Export Before Import:** Check for hardcoded `DEFINER` or `USE` directives (`Select-String -Path backup.sql -Pattern "DEFINER|^USE "`).
3. **Restore into a New Empty Target:**
   ```powershell
   mysql -u root -P 3307 -p -e "CREATE DATABASE IF NOT EXISTS infoman1_week17_restore_check CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
   cmd /c "mysql -u capstone_restore -P 3307 -p infoman1_week17_restore_check < backup.sql"
   cmd /c "mysql -u capstone_restore -P 3307 -p infoman1_week17_restore_check < week17\release\views.sql"
   ```
4. **Re-Apply Privileges:** Run `access_control.sql` targeting `infoman1_week17_restore_check`, then point `DB_URL` to `infoman1_week17_restore_check` to verify the application independently.

---

## 6. End-User Guide & Known Behavior

- **Supported Workflows:**
  - `READER` accounts can browse products, inspect stock quantities, view sales reports, and submit orders.
  - `MANAGER` accounts can additionally create products, update stock/prices, and delete unreferenced products.
- **Validation & Error Behavior:**
  - Ordering more units than `stock_quantity` triggers an atomic transaction rollback (`400 Bad Request`) so stock is never negative and no partial order header is saved.
  - Deleting a product or user referenced by `customer_orders` / `order_items` is blocked by foreign-key constraints (`409 Conflict`).
- **Scoped Limitations:**
  - Payment processing is simulated at order confirmation (`status = 'CONFIRMED'`).
  - Passwords and database secrets are never stored in the repository; each local deployment supplies its own credentials via environment variables.

---

## 7. Troubleshooting

- **`ERROR 1143: SELECT command denied` on a view:** Because views use `SQL SECURITY INVOKER`, ensure the reporting user has `SELECT` on both the view and its underlying base tables (`products`, `order_items`, `customer_orders`, `users`).
- **`Access denied` or `Public Key Retrieval is not allowed` on startup:** Confirm `DB_URL` includes `allowPublicKeyRetrieval=true` and `webdev2_app` has DML grants on the exact schema name in `DB_URL`.
- **Hibernate `Schema-validation: missing table` error:** Verify all 10 tables in `release/schema.sql` were executed against the target database before starting the JAR.
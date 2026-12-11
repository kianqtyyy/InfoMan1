# Final Setup, Configuration & Safe Restore Guide — INFOMAN1 Week 18

- **Student Name:** Kian Estigoy
- **Student ID:** 2511051
- **Database Release Repository:** `https://github.com/kianqtyyy/InfoMan1.git` (`week18/release/`)
- **Application Repository & Branch:** `https://github.com/kianqtyyy/WebDev2.git` (branch `finals`)

---

## 1. Prerequisites

- **Database Server:** MySQL `8.0+` (verified on MySQL `9.7.2` listening on port `3307`)
- **Application Runtime:** Java `21` (`21.0.8`), Spring Boot `3.2.3`, Maven Wrapper (`./mvnw`)

---

## 2. Clean Database Installation (`week18/release/`)

Follow the exact execution sequence in `week18/release/execution_order.md` against a newly created empty database:

1. **Create an Empty Target Database (as MySQL admin):**
   ```sql
   CREATE DATABASE IF NOT EXISTS `webdev2_week8`
     CHARACTER SET utf8mb4
     COLLATE utf8mb4_0900_ai_ci;
   ```
   *(For an isolated smoke-test or restore rehearsal, substitute an empty target name such as `infoman1_week18_restore_check`.)*

2. **Load Schema, Fictional Seed Data & Reporting Views in Order:**
   ```bash
   mysql -u root -P 3307 -p webdev2_week8 < week18/release/schema.sql
   mysql -u root -P 3307 -p webdev2_week8 < week18/release/seed.sql
   mysql -u root -P 3307 -p webdev2_week8 < week18/release/views.sql
   ```
   - `schema.sql` creates all 10 tables (`user_profiles`, `users`, `products`, `customer_orders`, `order_items`, `departments`, `employees`, `students`, `courses`, `enrollments`) with primary keys, unique constraints, and `RESTRICT` foreign keys.
   - `seed.sql` inserts baseline fictional accounts and products idempotently.
   - `views.sql` creates `product_sales_summary` and `order_summary_view` using `SQL SECURITY INVOKER` so no `root@localhost` `DEFINER` is embedded.

3. **Provision Sanitized Least-Privilege Identities:**
   Copy `week18/release/access_control.sql` to an untracked local file (e.g., `access_control.local.sql`), replace `<TARGET_DB>` with your target database name, and replace `<YOUR_LOCAL_*_PASSWORD>` placeholders locally:
   ```bash
   mysql -u root -P 3307 -p < access_control.local.sql
   ```
   - `webdev2_app`: Restricted DML-only runtime account (`SELECT, INSERT, UPDATE, DELETE`; all DDL blocked).
   - `webdev2_report`: Read-only reporting account (`SELECT` on reporting views and base reporting tables only; all writes and DDL blocked).
   - `capstone_backup` / `capstone_restore`: Separated backup and restore operational accounts.

---

## 3. Application Configuration & Startup (`webdev2` `finals` Branch)

Do not commit credentials or `.env` files. Set these environment variables in your terminal session before starting the application:

| Environment Variable | Purpose | Local Example |
| :--- | :--- | :--- |
| `DB_URL` | JDBC URL targeting the active schema | `jdbc:mysql://localhost:3307/webdev2_week8?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true` |
| `DB_USERNAME` | Restricted runtime MySQL username | `webdev2_app` |
| `DB_PASSWORD` | Local password for `webdev2_app` | `<YOUR_LOCAL_APP_PASSWORD>` |
| `APP_SEED_MANAGER_PASSWORD` | Local password for seeded `manager_demo` user | `<YOUR_LOCAL_MANAGER_PASS>` |
| `APP_SEED_READER_PASSWORD` | Local password for seeded `reader_demo` user | `<YOUR_LOCAL_READER_PASS>` |

### Package & Run (from `webdev2` repository root on branch `finals`)
```bash
./mvnw clean package -DskipTests
java -jar target/webdev2-0.0.1-SNAPSHOT.jar
```
- Hibernate runs with `spring.jpa.hibernate.ddl-auto=validate`, confirming the live MySQL schema matches the JPA entity definitions without altering tables at runtime.
- Open `http://localhost:8080` and sign in with `reader_demo` (`ROLE_READER`) or `manager_demo` (`ROLE_MANAGER`).

---

## 4. Smoke-Test Checklist

1. **Application CRUD & Role Check:** Sign in as `manager_demo`, create/edit a product, reload the page, and confirm persistence in MySQL (`SELECT * FROM products;`). Sign in as `reader_demo` and verify product mutation endpoints return `403 Forbidden`.
2. **Reporting View Verification (`webdev2_report`):**
   ```bash
   mysql -u webdev2_report -P 3307 -p webdev2_week8 -e "SELECT * FROM product_sales_summary; SELECT * FROM order_summary_view;"
   ```
3. **Least-Privilege DDL Block (`webdev2_app`):**
   ```bash
   mysql -u webdev2_app -P 3307 -p webdev2_week8 -e "DROP TABLE order_items;"
   ```
   Expected result: `ERROR 1142 (42000): DROP command denied to user 'webdev2_app'@'localhost'`.

---

## 5. Safe Backup & Separate-Target Restore Procedure

Never drop or overwrite `webdev2_week8` during backup testing. Always restore into a separate empty database:

1. **Export Logical Snapshot Without `CREATE DATABASE` / `USE` or GTID Metadata:**
   ```bash
   mysqldump -u capstone_backup -P 3307 -p --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF webdev2_week8 > backup.sql
   ```
2. **Inspect Dump Before Import:** Confirm no `DEFINER` or `USE` statements exist (`grep -rnE "DEFINER|^USE " backup.sql`).
3. **Restore into a Fresh Empty Database & Re-Apply Views/Grants:**
   ```bash
   mysql -u root -P 3307 -p -e "CREATE DATABASE IF NOT EXISTS infoman1_week18_restore_check CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
   mysql -u capstone_restore -P 3307 -p infoman1_week18_restore_check < backup.sql
   mysql -u capstone_restore -P 3307 -p infoman1_week18_restore_check < week18/release/views.sql
   ```
4. **Verify Row Counts & Application Startup Against Restore Target:** Point `DB_URL` to `infoman1_week18_restore_check` and launch `webdev2-0.0.1-SNAPSHOT.jar` to verify `ddl-auto=validate` and UI reads succeed independently.

---

## 6. Troubleshooting (Incorporating Week 17 Fixes)

- **`ERROR 1143: SELECT command denied` on `product_sales_summary` or `order_summary_view`:** Fixed in Week 17 by keeping views as `SQL SECURITY INVOKER` and granting `SELECT` on the underlying reporting tables (`products`, `order_items`, `customer_orders`, `users`) to `webdev2_report` in `week18/release/access_control.sql`.
- **`HibernateException: Schema-validation: missing table`:** Ensure all 10 tables in `week18/release/schema.sql` ran completely against the target database in `DB_URL` before starting the JAR.
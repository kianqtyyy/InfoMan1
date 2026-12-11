# Release Bundle Execution Order

Follow this exact sequence when installing the INFOMAN1 / WEBDEV2 Week 17 database release into a fresh empty MySQL 8.0 database:

1. **Create an Empty Target Database (Admin / Maintainer):**
   ```sql
   CREATE DATABASE IF NOT EXISTS `webdev2_week8`
     CHARACTER SET utf8mb4
     COLLATE utf8mb4_0900_ai_ci;
   ```
   *(For a clean restore or smoke-test rehearsal, substitute an empty target name such as `infoman1_week17_restore_check`.)*

2. **`schema.sql` — Base Tables & Constraints:**
   Creates `user_profiles`, `users`, `products`, `customer_orders`, and `order_items` with primary keys, unique constraints, and foreign keys (`user_profiles` and `users` must exist before `customer_orders` and `order_items`).

3. **`seed.sql` — Fictional Sample Data:**
   Populates baseline fictional users, products, and sample orders (`INSERT ... ON DUPLICATE KEY UPDATE`). Must run *after* `schema.sql` so foreign keys resolve cleanly.

4. **`views.sql` — Reporting Views (`SQL SECURITY INVOKER`):**
   Creates `order_summary_view` and `product_sales_summary`. Uses `SQL SECURITY INVOKER` so view execution does not depend on a source-specific `DEFINER` account.

5. **`access_control.sql` — Least-Privilege Accounts:**
   Provisions `'webdev2_app'@'localhost'` (DML-only runtime account), `'webdev2_report'@'localhost'` (read-only view access), and scoped backup/restore accounts after replacing `<TARGET_DB>` and `<..._PASSWORD>` placeholders locally.
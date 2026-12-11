# Backup and Restore Rehearsal Report — INFOMAN1 Week 17

## 1. Rehearsal Identifiers & Tool Versions

- **Date / Tester:** 03/12/2026 — Student Maintainer (`Declan`)
- **Source Database:** `webdev2_week8` (working development/release source on `localhost:3307`)
- **Restore Target Database:** `infoman1_week17_restore_check` (fresh empty database created specifically for restore verification; `webdev2_week8` was never dropped or overwritten)
- **MySQL Server / Client Version:** `mysql.exe Ver 9.7.2 for Win64 on x86_64 (MySQL Community Server - GPL)`
- **Dump Utility Version:** `mysqldump Ver 9.7.2 for Win64 on x86_64 (MySQL Community Server - GPL)`
- **Application Runtime:** Spring Boot `3.2.3` (`webdev2-0.0.1-SNAPSHOT.jar`), Java `21.0.8`

---

## 2. Export & Restore Commands Executed (Secrets Omitted)

### Step A — Export Logical Backup Without `CREATE DATABASE` / `USE` or GTIDs
```powershell
mysqldump -u root -P 3307 -p --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF webdev2_week8 -r "\$env:TEMP\backup_rehearsal.sql"
```
- `--single-transaction` ensured an atomic InnoDB snapshot without locking tables during export.
- `--no-create-db` prevented hardcoded `CREATE DATABASE` / `USE webdev2_week8;` statements from overwriting the source database on import.
- `--set-gtid-purged=OFF` avoided GTID system-variable conflicts on single-schema restore.
- No MySQL system schemas (`mysql`, `sys`, `information_schema`, `performance_schema`) or real personal credentials were exported.

### Step B — Pre-Import Inspection & View `DEFINER` Resolution
```powershell
Select-String -Path "\$env:TEMP\backup_rehearsal.sql" -Pattern "DEFINER|^USE "
```
**Finding:** Line 352 of the dump contained:
```sql
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
```
Because `product_sales_summary` had originally been created with `SQL SECURITY DEFINER`, `mysqldump` embedded `root@localhost` as the view definer. On a target server where `root@localhost` is absent or restricted, `DEFINER` views fail portability checks. Rather than embedding admin credentials, the view was recreated on the restore target using the sanitized `release/views.sql` bundle (`SQL SECURITY INVOKER`).

### Step C — Create Fresh Target & Import
```powershell
mysql -u root -P 3307 -p -e "CREATE DATABASE IF NOT EXISTS infoman1_week17_restore_check CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
cmd /c "mysql -u root -P 3307 -p infoman1_week17_restore_check < %TEMP%\backup_rehearsal.sql"
cmd /c "mysql -u root -P 3307 -p infoman1_week17_restore_check < week17\release\views.sql"
```

### Step D — Re-Apply Least-Privilege Runtime & Reporting Grants
Because logical dumps do not export `mysql.user` account grants, privileges were applied to the restored target using the `release/access_control.sql` pattern:
```sql
GRANT SELECT, INSERT, UPDATE, DELETE ON `infoman1_week17_restore_check`.* TO 'webdev2_app'@'localhost';
GRANT SELECT ON `infoman1_week17_restore_check`.`product_sales_summary` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `infoman1_week17_restore_check`.`order_summary_view` TO 'webdev2_report'@'localhost';
FLUSH PRIVILEGES;
```

---

## 3. Restored Data, View & Constraint Verification

### Row Counts Comparison (`webdev2_week8` vs. `infoman1_week17_restore_check`)
| Table | Source Count (`webdev2_week8`) | Restored Count (`infoman1_week17_restore_check`) | Status |
| :--- | :---: | :---: | :---: |
| `user_profiles` | 1 | 1 | Match |
| `users` | 4 | 4 | Match |
| `products` | 9 | 9 | Match |
| `customer_orders` | 5 | 5 | Match |
| `order_items` | 5 | 5 | Match |

### Restored Reporting View Check (`SELECT * FROM product_sales_summary LIMIT 5`)
| `product_id` | `sku` | `product_name` | `category` | `unit_price` | `stock_quantity` | `total_units_sold` | `total_revenue` |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 1 | `LAP-001` | Laptop | Electronics | 1200.00 | 7 | 4 | 4800.00 |
| 4 | `MOUSE-LOGI-01` | Wireless Gaming Mouse | Uncategorized | 49.99 | 24 | 1 | 49.99 |
| 5 | `SKU-999` | Wireless Gaming Mouse | Uncategorized | 49.99 | 25 | 0 | 0.00 |
| 6 | `SKU-ELE-500` | Wireless Gaming Mouse | Electronics | 49.99 | 25 | 0 | 0.00 |
| 7 | `SKU-ELE-02` | Wireless Gaming Mouse | Electronics | 49.99 | 25 | 0 | 0.00 |

### Foreign Key Constraints Verified on `infoman1_week17_restore_check`
| Constraint Name | Child Table | Referenced Parent Table |
| :--- | :--- | :--- |
| `FK9ni9y01cgm4kt2lp4d8smxm45` | `users` | `user_profiles` |
| `FKt8e9kp8f6kmy0a3rytsmkkr8g` | `customer_orders` | `users` |
| `FKb2vrrqy10nnyqhb5ergl5498r` | `order_items` | `customer_orders` |
| `FKocimc7dtr037rh4ls4l95nlfi` | `order_items` | `products` |
| `FKgy4qe3dnqrm3ktd76sxp7n4c2` | `employees` | `departments` |
| `FK8kf1u1857xgo56xbfmnif2c51` | `enrollments` | `students` |
| `FKho8mcicp4196ebpltdn9wl6co` | `enrollments` | `courses` |

---

## 4. Application Connection to Restore Target

A separate runtime invocation of `webdev2-0.0.1-SNAPSHOT.jar` was pointed explicitly at `infoman1_week17_restore_check` using the restricted `webdev2_app` account:
```powershell
\$env:DB_URL="jdbc:mysql://localhost:3307/infoman1_week17_restore_check?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true"
\$env:DB_USERNAME="webdev2_app"
\$env:DB_PASSWORD="<LOCAL_APP_PASSWORD>"
java -jar ..\webdev2\target\webdev2-0.0.1-SNAPSHOT.jar
```
**Outcome:**
- `HikariPool-1 - Start completed.` connected cleanly to `infoman1_week17_restore_check`.
- Hibernate `ddl-auto=validate` verified all 10 tables with zero schema errors.
- `Started Webdev2Application in 9.185 seconds` on `http://localhost:8080`, serving the restored product catalog and order history under least-privilege `webdev2_app` permissions.

---

## 5. Generating a Sanitized Sample Backup from `release/seed.sql`

To avoid committing operational dumps into version control, a sanitized `backup.sql` can be generated deterministically from the submitted `release/` bundle:
1. Create a clean database `infoman1_seed_sample` and load `release/schema.sql`, `release/seed.sql`, and `release/views.sql`.
2. Export the sanitized snapshot:
   ```powershell
   mysqldump -u capstone_backup -P 3307 -p --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF infoman1_seed_sample -r sanitized_backup.sql
   ```
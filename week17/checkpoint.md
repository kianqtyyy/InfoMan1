# Week 17 Release Packaging & UAT Checkpoint — INFOMAN1

- **Student:** Kian (`kianqtyyy`)
- **Repository:** `https://github.com/kianqtyyy/InfoMan1.git`
- **Course / Milestone:** INFOMAN1 — Week 17 Final Release Packaging, Backup/Restore Rehearsal & UAT
- **Database Engine:** MySQL Community Server `9.7.2` (port `3307`)
- **Connected Application:** `webdev2` (`week17` branch, Spring Boot `3.2.3`, Java `21.0.8`)
- **Completion Date:** 03/12/2026

---

## 1. Deliverable Inventory Checklist

| File Path | Status | Verification Summary |
| :--- | :---: | :--- |
| `week17/lecture.md` | Complete | Covers release reproducibility, `DEFINER` vs. `INVOKER` portability, `ERROR 1143` root-cause analysis, and least-privilege separation. |
| `week17/checkpoint.md` | Complete | Final milestone verification summary and pre-submission hygiene audit. |
| `week17/release/schema.sql` | Complete | Exact DDL for all 10 JPA-validated tables (`user_profiles`, `users`, `products`, `customer_orders`, `order_items`, `departments`, `employees`, `students`, `courses`, `enrollments`); no hardcoded `USE` statements. |
| `week17/release/seed.sql` | Complete | Idempotent fictional seed records (`INSERT ... ON DUPLICATE KEY UPDATE`) with zero real credentials. |
| `week17/release/views.sql` | Complete | Portable `SQL SECURITY INVOKER` definitions for `order_summary_view` and `product_sales_summary`. |
| `week17/release/access_control.sql` | Complete | Sanitized least-privilege template for `webdev2_app`, `webdev2_report`, `capstone_backup`, and `capstone_restore` using placeholders. |
| `week17/release/execution_order.md` | Complete | Exact 5-step clean-database installation sequence. |
| `week17/setup.md` | Complete | Maintainer installation/configuration guide, smoke-test checklist, safe restore steps, end-user workflows, and troubleshooting. |
| `week17/restore_report.md` | Complete | Rehearsal log exporting `webdev2_week8` into `infoman1_week17_restore_check`, resolving `DEFINER`, verifying row counts/FKs, and connecting `webdev2` JAR. |
| `week17/uat.md` | Complete | 5 UAT scenarios verified on `infoman1_week17_clean_test`, including `ERROR 1143` finding/fix and honest scope limitations. |

---

## 2. Verification Highlights

- **Clean-Install Rehearsal (`infoman1_week17_clean_test`):** Installed solely from `week17/release/` (`schema.sql` -> `seed.sql` -> `views.sql` -> `access_control.sql`) and verified all 5 UAT scenarios.
- **Backup & Restore Rehearsal (`infoman1_week17_restore_check`):** Exported `webdev2_week8` via `mysqldump --single-transaction --no-tablespaces --no-create-db --set-gtid-purged=OFF`, resolved line 352 `DEFINER='root'@'localhost'` via `release/views.sql`, confirmed identical row counts (`user_profiles`: 1, `users`: 4, `products`: 9, `customer_orders`: 5, `order_items`: 5) and all 7 foreign keys, and started `webdev2-0.0.1-SNAPSHOT.jar` (`Started Webdev2Application in 9.185 seconds`) connected to `infoman1_week17_restore_check`.
- **Constraint & Privilege Proof:**
  - Parent delete blocked by FK (`FKocimc7dtr037rh4ls4l95nlfi`): `ERROR 1451 (23000)`.
  - Runtime DDL blocked for `webdev2_app`: `ERROR 1142 (42000): DROP command denied`.
  - Reporting user `webdev2_report` verified read-only on `product_sales_summary` and `order_summary_view`.

---

## 3. Repository Hygiene & Pre-Push Audit

- Zero real database passwords, `.env` files, or local machine dumps (`backup_rehearsal.sql` kept strictly in `\$env:TEMP`) are tracked in `week17/`.
- Temporary test databases (`infoman1_week17_clean_test` and `infoman1_week17_restore_check`) were kept isolated so `webdev2_week8` remained untouched throughout testing.
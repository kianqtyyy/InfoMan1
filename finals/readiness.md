# Ongoing Assessment 6 — Release-Readiness Audit (`infoman1/week18`)

- **Student Name:** Kian Estigoy
- **Student ID:** 2511051
- **Database Release Repository:** `https://github.com/kianqtyyy/InfoMan1.git` (`week18/`)
- **Application Repository & Branch:** `https://github.com/kianqtyyy/WebDev2.git` (branch `finals`)
- **Walkthrough Video Reference:** Unlisted YouTube URL placed in `week18/submission.md`

---

## 1. File Manifest & Source Locations

| Artifact Path | Purpose | Status |
| :--- | :--- | :---: |
| `week18/submission.md` | Student details, repository URLs, frozen `webdev2` `finals` branch pointer, unlisted YouTube URL & known limitations | Ready |
| `week18/lecture.md` | Relational/3NF defense, SQL view interpretation, ACID/concurrency/savepoint reasoning, privilege/restore rationale & `ERROR 1143` diagnosis | Ready |
| `week18/setup.md` | Clean installation order, environment variable configuration, smoke tests & separate-target backup/restore guide | Ready |
| `week18/test_matrix.md` | 12 positive and negative verification cases (`TC-01` through `TC-12`) mapped to executed evidence | Ready |
| `week18/readiness.md` | Administrative release-readiness audit and file manifest | Ready |
| `week18/release/execution_order.md` | Exact installation order (`schema.sql` -> `seed.sql` -> `views.sql` -> `access_control.sql`) | Ready |
| `week18/release/schema.sql` | Complete normalized DDL (10 tables, PKs, UNIQUEs, `RESTRICT` FKs, no hardcoded `USE`) | Ready |
| `week18/release/seed.sql` | Idempotent fictional seed dataset (`INSERT ... ON DUPLICATE KEY UPDATE`) | Ready |
| `week18/release/views.sql` | Portable reporting views (`product_sales_summary`, `order_summary_view`) with `SQL SECURITY INVOKER` | Ready |
| `week18/release/access_control.sql` | Sanitized least-privilege grant template (`webdev2_app`, `webdev2_report`, `capstone_backup`, `capstone_restore`) | Ready |
| `week18/release/transactions.sql` | Atomic commit, rollback, and `SAVEPOINT` verification script (no hardcoded `USE`) | Ready |
| `week18/evidence/*` | Executed rehearsal output (`rehearsal_output.txt`), savepoint screenshots, privilege/revoke screenshots & verification log | Ready |
| `webdev2` (`finals` branch) | Frozen Spring Boot `3.2.3` / Java `21` / vanilla JS application source (`https://github.com/kianqtyyy/WebDev2/tree/finals`) | Frozen & Pushed |

---

## 2. Requirement-to-Document Traceability

| Final Project Requirement | Document & Release Reference |
| :--- | :--- |
| Student identity, problem scope & frozen app branch | `week18/submission.md` §1–2, `week18/lecture.md` §1 |
| Relational schema, PK/FK constraints, functional dependencies, 3NF & delete policy | `week18/release/schema.sql`, `week18/lecture.md` §1, `week18/test_matrix.md` (`TC-02`, `TC-04`) |
| Persisted application CRUD for two principal resources | `week18/setup.md` §4, `week18/test_matrix.md` (`TC-03`), `webdev2` (`finals` branch) |
| Joined/aggregated reporting views & dynamic base-table refresh | `week18/release/views.sql`, `week18/lecture.md` §2, `week18/evidence/rehearsal_output.txt` |
| Atomic multi-record commit/rollback, concurrency lock & SQL `SAVEPOINT` | `week18/release/transactions.sql`, `week18/lecture.md` §3, `week18/evidence/mysql_savepoint_*.png` |
| Restricted runtime/report accounts, denied DDL/writes & `REVOKE` | `week18/release/access_control.sql`, `week18/lecture.md` §4, `week18/evidence/*_denied.png` |
| Clean startup, automated tests, defect diagnosis & separate-target restore | `week18/setup.md` §5–6, `week18/test_matrix.md` (`TC-11`–`TC-12`), `week18/lecture.md` §5 |
| Individual ownership & honest known limitations | `week18/submission.md` §1 & §4, `week18/lecture.md` §5 |

---

## 3. Repository, Secret Hygiene & Video Playback Audit

- **Repository Visibility & Access:** Both `infoman1` (`main` branch, `week18/`) and `webdev2` (`finals` branch) are accessible via GitHub URLs with intact relative paths.
- **Secret Hygiene Check:** Verified `week18/` contains zero database passwords, `.env` files, personal local paths, or `DEFINER` clauses.
- **Walkthrough Video Audit:** Unlisted YouTube video URL linked in `week18/submission.md` and verified playable while signed out with clear screen capture and audible narration.
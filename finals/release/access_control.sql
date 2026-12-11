CREATE USER IF NOT EXISTS 'webdev2_app'@'localhost' IDENTIFIED BY '<YOUR_LOCAL_APP_PASSWORD>';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'webdev2_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON `<TARGET_DB>`.* TO 'webdev2_app'@'localhost';

CREATE USER IF NOT EXISTS 'webdev2_report'@'localhost' IDENTIFIED BY '<YOUR_LOCAL_REPORT_PASSWORD>';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`product_sales_summary` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`order_summary_view` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`products` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`order_items` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`customer_orders` TO 'webdev2_report'@'localhost';
GRANT SELECT ON `<TARGET_DB>`.`users` TO 'webdev2_report'@'localhost';

CREATE USER IF NOT EXISTS 'capstone_backup'@'localhost' IDENTIFIED BY '<YOUR_LOCAL_BACKUP_PASSWORD>';
GRANT SELECT, LOCK TABLES, SHOW VIEW, TRIGGER ON `<TARGET_DB>`.* TO 'capstone_backup'@'localhost';

CREATE USER IF NOT EXISTS 'capstone_restore'@'localhost' IDENTIFIED BY '<YOUR_LOCAL_RESTORE_PASSWORD>';
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, ALTER, INDEX, REFERENCES, CREATE VIEW, SHOW VIEW
  ON `<TARGET_DB>`.* TO 'capstone_restore'@'localhost';

FLUSH PRIVILEGES;

SHOW GRANTS FOR 'webdev2_app'@'localhost';
SHOW GRANTS FOR 'webdev2_report'@'localhost';
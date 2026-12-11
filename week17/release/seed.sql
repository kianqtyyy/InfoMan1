INSERT INTO `user_profiles` (`id`, `bio`, `phone_number`) VALUES
  (1, 'Capstone inventory coordinator (fictional)', '555-0101'),
  (2, 'Department buyer account (fictional)', '555-0102')
ON DUPLICATE KEY UPDATE `bio` = VALUES(`bio`), `phone_number` = VALUES(`phone_number`);

INSERT INTO `users` (`id`, `username`, `profile_id`, `email`, `password_hash`, `role`) VALUES
  (1, 'capstone_user', 1, 'capstone.user@example.test', NULL, 'READER'),
  (2, 'justice_singh', 2, 'justice.singh@example.test', NULL, 'READER')
ON DUPLICATE KEY UPDATE `email` = VALUES(`email`), `role` = VALUES(`role`);

INSERT INTO `products` (`id`, `name`, `price`, `sku`, `stock_quantity`, `category`) VALUES
  (1, 'Laptop', 1200.00, 'LAP-1001', 10, 'Electronics'),
  (2, 'Wireless Gaming Mouse', 49.99, 'MSE-2001', 25, 'Electronics'),
  (3, 'Mechanical Keyboard', 89.50, 'KEY-3001', 18, 'Peripherals'),
  (4, 'Release Monitor', 190.00, 'REL-17-01', 8, 'Electronics')
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `price` = VALUES(`price`),
  `stock_quantity` = VALUES(`stock_quantity`),
  `category` = VALUES(`category`);

INSERT INTO `customer_orders` (`id`, `order_date`, `status`, `user_id`) VALUES
  (1, '2026-10-15', 'CONFIRMED', 1),
  (2, '2026-11-12', 'CONFIRMED', 2),
  (3, '2026-12-02', 'CONFIRMED', 1)
ON DUPLICATE KEY UPDATE `order_date` = VALUES(`order_date`), `status` = VALUES(`status`);

INSERT INTO `order_items` (`id`, `price`, `quantity`, `order_id`, `product_id`) VALUES
  (1, 1200.00, 1, 1, 1),
  (2, 1200.00, 2, 2, 1),
  (3, 190.00, 2, 3, 4)
ON DUPLICATE KEY UPDATE `price` = VALUES(`price`), `quantity` = VALUES(`quantity`);
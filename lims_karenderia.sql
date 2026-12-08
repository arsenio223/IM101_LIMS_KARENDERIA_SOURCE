-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 08, 2026 at 01:30 AM
-- Server version: 10.4.28-MariaDB
-- PHP Version: 8.2.4

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
SET FOREIGN_KEY_CHECKS = 0;
START TRANSACTION;
SET time_zone = "+00:00";

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database Creation
--
CREATE DATABASE IF NOT EXISTS `lims_karenderia` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `lims_karenderia`;

-- --------------------------------------------------------

--
-- 1. TABLE CREATION (With Keys, Constraints, and Indexes)
--

-- Table structure for table `customer`
DROP TABLE IF EXISTS `customer`;
CREATE TABLE `customer` (
  `customer_id` int(11) NOT NULL AUTO_INCREMENT,
  `customer_name` varchar(100) NOT NULL,
  `contact_number` varchar(20) NOT NULL,
  PRIMARY KEY (`customer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `product`
DROP TABLE IF EXISTS `product`;
CREATE TABLE `product` (
  `product_id` int(11) NOT NULL AUTO_INCREMENT,
  `product_name` varchar(100) NOT NULL,
  `selling_price` decimal(10,2) NOT NULL,
  `cost_price` decimal(10,2) NOT NULL,
  PRIMARY KEY (`product_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `inventory`
DROP TABLE IF EXISTS `inventory`;
CREATE TABLE `inventory` (
  `inventory_id` int(11) NOT NULL AUTO_INCREMENT,
  `product_id` int(11) NOT NULL,
  `quantity_on_hand` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`inventory_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `inventory_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `product` (`product_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `staff`
DROP TABLE IF EXISTS `staff`;
CREATE TABLE `staff` (
  `staff_id` int(11) NOT NULL AUTO_INCREMENT,
  `full_name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role` varchar(20) DEFAULT 'staff',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`staff_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `purchase`
DROP TABLE IF EXISTS `purchase`;
CREATE TABLE `purchase` (
  `purchase_id` int(11) NOT NULL AUTO_INCREMENT,
  `customer_id` int(11) NOT NULL,
  `staff_id` int(11) NOT NULL,
  `purchase_date` date NOT NULL,
  `total_amount` decimal(10,2) NOT NULL,
  PRIMARY KEY (`purchase_id`),
  KEY `customer_id` (`customer_id`),
  KEY `staff_id` (`staff_id`),
  CONSTRAINT `purchase_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customer` (`customer_id`),
  CONSTRAINT `purchase_ibfk_2` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `purchase_detail`
DROP TABLE IF EXISTS `purchase_detail`;
CREATE TABLE `purchase_detail` (
  `detail_id` int(11) NOT NULL AUTO_INCREMENT,
  `purchase_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity` int(11) NOT NULL,
  `subtotal` decimal(10,2) NOT NULL,
  PRIMARY KEY (`detail_id`),
  KEY `purchase_id` (`purchase_id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `purchase_detail_ibfk_1` FOREIGN KEY (`purchase_id`) REFERENCES `purchase` (`purchase_id`) ON DELETE CASCADE,
  CONSTRAINT `purchase_detail_ibfk_2` FOREIGN KEY (`product_id`) REFERENCES `product` (`product_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `sales`
DROP TABLE IF EXISTS `sales`;
CREATE TABLE `sales` (
  `sales_id` int(11) NOT NULL AUTO_INCREMENT,
  `staff_id` int(11) NOT NULL,
  `sales_date` date NOT NULL,
  `total_sales` decimal(10,2) NOT NULL,
  `total_profit` decimal(10,2) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`sales_id`),
  KEY `staff_id` (`staff_id`),
  CONSTRAINT `sales_ibfk_1` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Table structure for table `sales_line_item`
DROP TABLE IF EXISTS `sales_line_item`;
CREATE TABLE `sales_line_item` (
  `line_item_id` int(11) NOT NULL AUTO_INCREMENT,
  `sales_id` int(11) NOT NULL,
  `dish_name` varchar(100) NOT NULL,
  `capital_per_dish` decimal(10,2) NOT NULL,
  `price_per_order` decimal(10,2) NOT NULL,
  `quantity_sold` int(11) NOT NULL,
  `line_capital` decimal(10,2) NOT NULL,
  `line_sales` decimal(10,2) NOT NULL,
  PRIMARY KEY (`line_item_id`),
  KEY `sales_id` (`sales_id`),
  CONSTRAINT `sales_line_item_ibfk_1` FOREIGN KEY (`sales_id`) REFERENCES `sales` (`sales_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- Support Tables for Triggers and Transactions
DROP TABLE IF EXISTS `activity_log`;
CREATE TABLE `activity_log` (
  `log_id` int(11) NOT NULL AUTO_INCREMENT,
  `staff_id` int(11) DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `details` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`log_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DROP TABLE IF EXISTS `sales_audit`;
CREATE TABLE `sales_audit` (
  `audit_id` int(11) NOT NULL AUTO_INCREMENT,
  `sales_id` int(11) NOT NULL,
  `old_total` decimal(10,2) DEFAULT NULL,
  `new_total` decimal(10,2) DEFAULT NULL,
  `old_profit` decimal(10,2) DEFAULT NULL,
  `new_profit` decimal(10,2) DEFAULT NULL,
  `changed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`audit_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DROP TABLE IF EXISTS `deleted_sales_archive`;
CREATE TABLE `deleted_sales_archive` (
  `archive_id` int(11) NOT NULL AUTO_INCREMENT,
  `sales_id` int(11) NOT NULL,
  `staff_id` int(11) DEFAULT NULL,
  `sales_date` date DEFAULT NULL,
  `total_sales` decimal(10,2) DEFAULT NULL,
  `total_profit` decimal(10,2) DEFAULT NULL,
  `deleted_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`archive_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DROP TABLE IF EXISTS `price_history`;
CREATE TABLE `price_history` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `product_id` int(11) NOT NULL,
  `old_price` decimal(10,2) NOT NULL,
  `new_price` decimal(10,2) NOT NULL,
  `changed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `product_id` (`product_id`),
  CONSTRAINT `price_history_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `product` (`product_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- 2. SAMPLE DATA (10+ records per main table)
--

-- Staff (10 Records)
INSERT INTO `staff` (`full_name`, `email`, `password`, `role`) VALUES
('John Ericson Lim', 'owner@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'owner'),
('Joseph Benedict', 'joseph@lims.com', '$2y$10$NideaWAG4CqBg1q5c2gdOutwp7Ep8AylEHec0XtihMJDempfSJfHi', 'staff'),
('Michael Smith', 'michael@lims.com', '$2y$10$qrMuYNTZDIk6C394B1U5YuhuoXn4XI/9Twf2f0DZNky17Qk7m66Hi', 'staff'),
('Art Cruz', 'art@lims.com', '$2y$10$cIfKWOoihMmPALXmrnkf6umuXlSsLmh3o8OTOktOVcqPZL.0txBT.', 'staff'),
('Sarah Connor', 'sarah@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff'),
('John Doe', 'johndoe@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff'),
('Jane Smith', 'janesmith@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff'),
('Robert Downey', 'robert@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff'),
('Chris Evans', 'chris@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff'),
('Scarlett Johansson', 'scarlett@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'staff');

-- Customer (10 Records)
INSERT INTO `customer` (`customer_name`, `contact_number`) VALUES
('Jhunmark', '12345678911'),
('Milo', '0591238512'),
('Tipsy D', '543781239'),
('Alice Wonder', '09123456789'),
('Bob Builder', '09987654321'),
('Charlie Brown', '09111222333'),
('Diana Prince', '09444555666'),
('Evan Peters', '09777888999'),
('Fiona Gallagher', '09222333444'),
('George Costanza', '09555666777');

-- Product (10 Records)
INSERT INTO `product` (`product_name`, `selling_price`, `cost_price`) VALUES
('Fried Rice', 200.00, 150.00),
('Fried Chicken', 99.00, 49.00),
('Chicken Adobo', 150.00, 100.00),
('Pancit Canton', 120.00, 80.00),
('Lumpia Shanghai', 80.00, 50.00),
('Sinigang na Baboy', 180.00, 130.00),
('Kare-Kare', 250.00, 180.00),
('Lechon Kawali', 220.00, 160.00),
('Halo-Halo', 100.00, 60.00),
('Leche Flan', 90.00, 55.00);

-- Inventory (1 record per product)
INSERT INTO `inventory` (`product_id`, `quantity_on_hand`) VALUES
(1, 50), (2, 40), (3, 30), (4, 25), (5, 60), (6, 15), (7, 10), (8, 20), (9, 35), (10, 45);

-- Purchases (10 Records)
INSERT INTO `purchase` (`customer_id`, `staff_id`, `purchase_date`, `total_amount`) VALUES
(1, 2, '2026-12-08', 990.00),
(2, 3, '2026-12-08', 400.00),
(3, 4, '2026-12-08', 5049.00),
(4, 2, '2026-12-08', 792.00),
(5, 5, '2026-12-08', 150.00),
(6, 3, '2026-12-08', 250.00),
(7, 4, '2026-12-08', 180.00),
(8, 2, '2026-12-08', 100.00),
(9, 5, '2026-12-08', 220.00),
(10, 3, '2026-12-08', 90.00);

-- Purchase Details (10 Records)
INSERT INTO `purchase_detail` (`purchase_id`, `product_id`, `quantity`, `subtotal`) VALUES
(1, 2, 10, 990.00),
(2, 1, 2, 400.00),
(3, 2, 51, 5049.00),
(4, 2, 8, 792.00),
(5, 3, 1, 150.00),
(6, 7, 1, 250.00),
(7, 6, 1, 180.00),
(8, 9, 1, 100.00),
(9, 8, 1, 220.00),
(10, 10, 1, 90.00);

-- Sales (10 Records)
INSERT INTO `sales` (`staff_id`, `sales_date`, `total_sales`, `total_profit`) VALUES
(1, '2026-12-08', 1000.00, 250.00),
(2, '2026-12-08', 2000.00, 500.00),
(3, '2026-12-08', 1500.00, 300.00),
(4, '2026-12-08', 500.00, 100.00),
(5, '2026-12-08', 1200.00, 200.00),
(1, '2026-12-07', 800.00, 150.00),
(2, '2026-12-07', 1100.00, 250.00),
(3, '2026-12-07', 900.00, 180.00),
(4, '2026-12-07', 700.00, 120.00),
(5, '2026-12-07', 1300.00, 280.00);

-- Sales Line Items (10 Records)
INSERT INTO `sales_line_item` (`sales_id`, `dish_name`, `capital_per_dish`, `price_per_order`, `quantity_sold`, `line_capital`, `line_sales`) VALUES
(1, 'Fried Chicken', 49.00, 99.00, 10, 490.00, 990.00),
(2, 'Fried Rice', 150.00, 200.00, 20, 3000.00, 4000.00),
(3, 'Chicken Adobo', 100.00, 150.00, 5, 500.00, 750.00),
(4, 'Pancit Canton', 80.00, 120.00, 10, 800.00, 1200.00),
(5, 'Lumpia Shanghai', 50.00, 80.00, 15, 750.00, 1200.00),
(6, 'Sinigang na Baboy', 130.00, 180.00, 5, 650.00, 900.00),
(7, 'Kare-Kare', 180.00, 250.00, 4, 720.00, 1000.00),
(8, 'Lechon Kawali', 160.00, 220.00, 5, 800.00, 1100.00),
(9, 'Halo-Halo', 60.00, 100.00, 10, 600.00, 1000.00),
(10, 'Leche Flan', 55.00, 90.00, 8, 440.00, 720.00);

-- --------------------------------------------------------

--
-- 3. DATABASE OBJECTS (12 Total)
--

DELIMITER $$

-- 3 TRANSACTIONS
DROP PROCEDURE IF EXISTS `txn_save_daily_entry`$$
CREATE PROCEDURE `txn_save_daily_entry` (IN `p_staff_id` INT, IN `p_date` DATE, IN `p_total_sales` DECIMAL(10,2), IN `p_total_profit` DECIMAL(10,2), OUT `p_new_sales_id` INT)   BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    INSERT INTO sales (staff_id, sales_date, total_sales, total_profit) VALUES (p_staff_id, p_date, p_total_sales, p_total_profit);
    SET p_new_sales_id = LAST_INSERT_ID();
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `txn_update_product_price`$$
CREATE PROCEDURE `txn_update_product_price` (IN `p_product_id` INT, IN `p_new_price` DECIMAL(10,2))   BEGIN
    DECLARE v_old_price DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT selling_price INTO v_old_price FROM product WHERE product_id = p_product_id;
    UPDATE product SET selling_price = p_new_price WHERE product_id = p_product_id;
    INSERT INTO price_history (product_id, old_price, new_price) VALUES (p_product_id, v_old_price, p_new_price);
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `txn_delete_order`$$
CREATE PROCEDURE `txn_delete_order` (IN `p_purchase_id` INT)   BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    UPDATE inventory i JOIN purchase_detail pd ON i.product_id = pd.product_id
    SET i.quantity_on_hand = i.quantity_on_hand + pd.quantity WHERE pd.purchase_id = p_purchase_id;
    DELETE FROM purchase WHERE purchase_id = p_purchase_id;
    COMMIT;
END$$

-- 3 STORED PROCEDURES
DROP PROCEDURE IF EXISTS `sp_restock_product`$$
CREATE PROCEDURE `sp_restock_product` (IN `p_product_id` INT, IN `p_qty` INT)   BEGIN
    UPDATE inventory SET quantity_on_hand = quantity_on_hand + p_qty WHERE product_id = p_product_id;
END$$

DROP PROCEDURE IF EXISTS `sp_generate_daily_report`$$
CREATE PROCEDURE `sp_generate_daily_report` (IN `p_date` DATE)   BEGIN
    SELECT s.sales_id, s.total_sales, s.total_profit,
           (SELECT COUNT(*) FROM sales_line_item li WHERE li.sales_id = s.sales_id) as items
    FROM sales s WHERE s.sales_date = p_date;
END$$

DROP PROCEDURE IF EXISTS `sp_process_order`$$
CREATE PROCEDURE `sp_process_order` (IN `p_customer_id` INT, IN `p_staff_id` INT, IN `p_date` DATE, IN `p_product_id` INT, IN `p_qty` INT, IN `p_price` DECIMAL(10,2))   BEGIN
    DECLARE v_stock INT;
    DECLARE v_purchase_id INT;
    START TRANSACTION;
    SELECT quantity_on_hand INTO v_stock FROM inventory WHERE product_id = p_product_id FOR UPDATE;
    IF v_stock >= p_qty THEN
        INSERT INTO purchase (customer_id, staff_id, purchase_date, total_amount) VALUES (p_customer_id, p_staff_id, p_date, (p_qty * p_price));
        SET v_purchase_id = LAST_INSERT_ID();
        INSERT INTO purchase_detail (purchase_id, product_id, quantity, subtotal) VALUES (v_purchase_id, p_product_id, p_qty, (p_qty * p_price));
        UPDATE inventory SET quantity_on_hand = quantity_on_hand - p_qty WHERE product_id = p_product_id;
        COMMIT;
    ELSE
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock.';
    END IF;
END$$

-- 3 FUNCTIONS
DROP FUNCTION IF EXISTS `fn_get_daily_total`$$
CREATE FUNCTION `fn_get_daily_total` (`p_date` DATE) RETURNS DECIMAL(10,2) READS SQL DATA BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_sales), 0) INTO total FROM sales WHERE sales_date = p_date;
    RETURN total;
END$$

DROP FUNCTION IF EXISTS `fn_get_stock_status`$$
CREATE FUNCTION `fn_get_stock_status` (`p_product_id` INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_general_ci READS SQL DATA BEGIN
    DECLARE qty INT;
    SELECT COALESCE(quantity_on_hand, 0) INTO qty FROM inventory WHERE product_id = p_product_id;
    IF qty = 0 THEN RETURN 'Out of Stock';
    ELSEIF qty < 10 THEN RETURN 'Low Stock';
    ELSE RETURN 'In Stock';
    END IF;
END$$

DROP FUNCTION IF EXISTS `fn_get_customer_total`$$
CREATE FUNCTION `fn_get_customer_total` (`p_customer_id` INT) RETURNS DECIMAL(10,2) READS SQL DATA BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_amount), 0) INTO total FROM purchase WHERE customer_id = p_customer_id;
    RETURN total;
END$$

-- 3 TRIGGERS
DROP TRIGGER IF EXISTS `trg_sales_after_insert`$$
CREATE TRIGGER `trg_sales_after_insert` AFTER INSERT ON `sales` FOR EACH ROW BEGIN
    INSERT INTO activity_log (staff_id, action, details)
    VALUES (NEW.staff_id, 'NEW_SALE', CONCAT('Recorded sale #', NEW.sales_id, ' dated ', NEW.sales_date, ' | Total Sales: ', NEW.total_sales, ' | Profit: ', NEW.total_profit));
END$$

DROP TRIGGER IF EXISTS `trg_sales_after_update`$$
CREATE TRIGGER `trg_sales_after_update` AFTER UPDATE ON `sales` FOR EACH ROW BEGIN
    IF (OLD.total_sales <> NEW.total_sales OR OLD.total_profit <> NEW.total_profit) THEN
        INSERT INTO sales_audit (sales_id, old_total, new_total, old_profit, new_profit)
        VALUES (NEW.sales_id, OLD.total_sales, NEW.total_sales, OLD.total_profit, NEW.total_profit);
    END IF;
END$$

DROP TRIGGER IF EXISTS `trg_sales_before_delete`$$
CREATE TRIGGER `trg_sales_before_delete` BEFORE DELETE ON `sales` FOR EACH ROW BEGIN
    INSERT INTO deleted_sales_archive (sales_id, staff_id, sales_date, total_sales, total_profit)
    VALUES (OLD.sales_id, OLD.staff_id, OLD.sales_date, OLD.total_sales, OLD.total_profit);
END$$

DELIMITER ;

<<<<<<< HEAD
=======
-- --------------------------------------------------------

--
-- Table structure for table `sales_audit`
--

DROP TABLE IF EXISTS `sales_audit`;
CREATE TABLE `sales_audit` (
  `audit_id` int(11) NOT NULL,
  `sales_id` int(11) NOT NULL,
  `old_total` decimal(10,2) DEFAULT NULL,
  `new_total` decimal(10,2) DEFAULT NULL,
  `old_profit` decimal(10,2) DEFAULT NULL,
  `new_profit` decimal(10,2) DEFAULT NULL,
  `changed_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sales_line_item`
--

DROP TABLE IF EXISTS `sales_line_item`;
CREATE TABLE `sales_line_item` (
  `line_item_id` int(11) NOT NULL,
  `sales_id` int(11) NOT NULL,
  `dish_name` varchar(100) NOT NULL,
  `capital_per_dish` decimal(10,2) NOT NULL,
  `price_per_order` decimal(10,2) NOT NULL,
  `quantity_sold` int(11) NOT NULL,
  `line_capital` decimal(10,2) NOT NULL,
  `line_sales` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `sales_line_item`
--

INSERT INTO `sales_line_item` (`line_item_id`, `sales_id`, `dish_name`, `capital_per_dish`, `price_per_order`, `quantity_sold`, `line_capital`, `line_sales`) VALUES
(12, 7, 'Fried Chicken', 49.00, 99.00, 10, 490.00, 990.00),
(43, 29, 'Fried Chicken', 49.00, 99.00, 10, 490.00, 990.00),
(44, 30, 'Fried Rice', 150.00, 200.00, 20, 3000.00, 4000.00),
(45, 31, 'Fried Chicken', 49.00, 99.00, 51, 2499.00, 5049.00),
(46, 32, 'Fried Chicken', 49.00, 99.00, 8, 392.00, 792.00);

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--
DROP TABLE IF EXISTS `price_history`;
CREATE TABLE price_history (
  id int(11) NOT NULL AUTO_INCREMENT,
  product_id int(11) NOT NULL,
  old_price decimal(10,2) NOT NULL,
  new_price decimal(10,2) NOT NULL,
  changed_at timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (id),
  KEY product_id (product_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DROP TABLE IF EXISTS `staff`;
CREATE TABLE `staff` (
  `staff_id` int(11) NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `role` varchar(20) DEFAULT 'staff'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `staff`
--

INSERT INTO `staff` (`staff_id`, `full_name`, `email`, `password`, `created_at`, `role`) VALUES
(1, 'John Ericson Lim', 'owner@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', '2026-11-26 04:52:47', 'owner'),
(2, 'Joseph Benedict', 'Joseph@gmail.com', '$2y$10$NideaWAG4CqBg1q5c2gdOutwp7Ep8AylEHec0XtihMJDempfSJfHi', '2026-11-26 06:22:02', 'staff'),
(3, 'Michael', 'michael@gmail.com', '$2y$10$qrMuYNTZDIk6C394B1U5YuhuoXn4XI/9Twf2f0DZNky17Qk7m66Hi', '2026-12-06 13:30:57', 'staff'),
(4, 'Art Cruz', 'art@gmail.com', '$2y$10$cIfKWOoihMmPALXmrnkf6umuXlSsLmh3o8OTOktOVcqPZL.0txBT.', '2026-12-06 14:58:49', 'staff');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `activity_log`
--
ALTER TABLE `activity_log`
  ADD PRIMARY KEY (`log_id`);

--
-- Indexes for table `customer`
--
ALTER TABLE `customer`
  ADD PRIMARY KEY (`customer_id`);

--
-- Indexes for table `deleted_sales_archive`
--
ALTER TABLE `deleted_sales_archive`
  ADD PRIMARY KEY (`archive_id`);

--
-- Indexes for table `inventory`
--
ALTER TABLE `inventory`
  ADD PRIMARY KEY (`inventory_id`),
  ADD KEY `product_id` (`product_id`);

--
-- Indexes for table `product`
--
ALTER TABLE `product`
  ADD PRIMARY KEY (`product_id`);

--
-- Indexes for table `purchase`
--
ALTER TABLE `purchase`
  ADD PRIMARY KEY (`purchase_id`),
  ADD KEY `customer_id` (`customer_id`),
  ADD KEY `staff_id` (`staff_id`);

--
-- Indexes for table `purchase_detail`
--
ALTER TABLE `purchase_detail`
  ADD PRIMARY KEY (`detail_id`),
  ADD KEY `purchase_id` (`purchase_id`),
  ADD KEY `product_id` (`product_id`);

--
-- Indexes for table `sales`
--
ALTER TABLE `sales`
  ADD PRIMARY KEY (`sales_id`),
  ADD KEY `staff_id` (`staff_id`);

--
-- Indexes for table `sales_audit`
--
ALTER TABLE `sales_audit`
  ADD PRIMARY KEY (`audit_id`);

--
-- Indexes for table `sales_line_item`
--
ALTER TABLE `sales_line_item`
  ADD PRIMARY KEY (`line_item_id`),
  ADD KEY `sales_id` (`sales_id`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`staff_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `activity_log`
--
ALTER TABLE `activity_log`
  MODIFY `log_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=33;

--
-- AUTO_INCREMENT for table `customer`
--
ALTER TABLE `customer`
  MODIFY `customer_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `deleted_sales_archive`
--
ALTER TABLE `deleted_sales_archive`
  MODIFY `archive_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=28;

--
-- AUTO_INCREMENT for table `inventory`
--
ALTER TABLE `inventory`
  MODIFY `inventory_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `product`
--
ALTER TABLE `product`
  MODIFY `product_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `purchase`
--
ALTER TABLE `purchase`
  MODIFY `purchase_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=33;

--
-- AUTO_INCREMENT for table `purchase_detail`
--
ALTER TABLE `purchase_detail`
  MODIFY `detail_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=45;

--
-- AUTO_INCREMENT for table `sales`
--
ALTER TABLE `sales`
  MODIFY `sales_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=33;

--
-- AUTO_INCREMENT for table `sales_audit`
--
ALTER TABLE `sales_audit`
  MODIFY `audit_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `sales_line_item`
--
ALTER TABLE `sales_line_item`
  MODIFY `line_item_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=47;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `staff_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `inventory`
--
ALTER TABLE `inventory`
  ADD CONSTRAINT `inventory_ibfk_1` FOREIGN KEY (`product_id`) REFERENCES `product` (`product_id`) ON DELETE CASCADE;

--
-- Constraints for table `purchase`
--
ALTER TABLE `purchase`
  ADD CONSTRAINT `purchase_ibfk_1` FOREIGN KEY (`customer_id`) REFERENCES `customer` (`customer_id`),
  ADD CONSTRAINT `purchase_ibfk_2` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`);

--
-- Constraints for table `purchase_detail`
--
ALTER TABLE `purchase_detail`
  ADD CONSTRAINT `purchase_detail_ibfk_1` FOREIGN KEY (`purchase_id`) REFERENCES `purchase` (`purchase_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `purchase_detail_ibfk_2` FOREIGN KEY (`product_id`) REFERENCES `product` (`product_id`);

--
-- Constraints for table `sales`
--
ALTER TABLE `sales`
  ADD CONSTRAINT `sales_ibfk_1` FOREIGN KEY (`staff_id`) REFERENCES `staff` (`staff_id`);

--
-- Constraints for table `sales_line_item`
--
ALTER TABLE `sales_line_item`
  ADD CONSTRAINT `sales_line_item_ibfk_1` FOREIGN KEY (`sales_id`) REFERENCES `sales` (`sales_id`) ON DELETE CASCADE;
>>>>>>> ec51f7414e701ba8cf26f661b4e463dc98d02743
COMMIT;
SET FOREIGN_KEY_CHECKS = 1;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
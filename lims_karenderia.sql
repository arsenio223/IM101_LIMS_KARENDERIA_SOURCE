-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 06, 2026 at 05:12 PM
-- Server version: 10.4.28-MariaDB
-- PHP Version: 8.2.4

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `lims_karenderia`
--
CREATE DATABASE IF NOT EXISTS `lims_karenderia` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `lims_karenderia`;

DELIMITER $$
--
-- Procedures
--
DROP PROCEDURE IF EXISTS `sp_generate_daily_report`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_generate_daily_report` (IN `p_date` DATE)   BEGIN
    SELECT s.sales_id, s.total_sales, s.total_profit,
           (SELECT COUNT(*) FROM sales_line_item li WHERE li.sales_id = s.sales_id) as items
    FROM sales s WHERE s.sales_date = p_date;
END$$

DROP PROCEDURE IF EXISTS `sp_process_order`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_process_order` (IN `p_customer_id` INT, IN `p_staff_id` INT, IN `p_date` DATE, IN `p_product_id` INT, IN `p_qty` INT, IN `p_price` DECIMAL(10,2))   BEGIN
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

DROP PROCEDURE IF EXISTS `sp_restock_product`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_restock_product` (IN `p_product_id` INT, IN `p_qty` INT)   BEGIN
    UPDATE inventory SET quantity_on_hand = quantity_on_hand + p_qty WHERE product_id = p_product_id;
END$$

DROP PROCEDURE IF EXISTS `txn_delete_order`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `txn_delete_order` (IN `p_purchase_id` INT)   BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    UPDATE inventory i JOIN purchase_detail pd ON i.product_id = pd.product_id
    SET i.quantity_on_hand = i.quantity_on_hand + pd.quantity WHERE pd.purchase_id = p_purchase_id;
    DELETE FROM purchase WHERE purchase_id = p_purchase_id;
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `txn_save_daily_entry`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `txn_save_daily_entry` (IN `p_staff_id` INT, IN `p_date` DATE, IN `p_total_sales` DECIMAL(10,2), IN `p_total_profit` DECIMAL(10,2), OUT `p_new_sales_id` INT)   BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    INSERT INTO sales (staff_id, sales_date, total_sales, total_profit) 
    VALUES (p_staff_id, p_date, p_total_sales, p_total_profit);
    
    
    SET p_new_sales_id = LAST_INSERT_ID();
    
    COMMIT;
END$$

DROP PROCEDURE IF EXISTS `txn_update_product_price`$$
CREATE DEFINER=`root`@`localhost` PROCEDURE `txn_update_product_price` (IN `p_product_id` INT, IN `p_new_price` DECIMAL(10,2))   BEGIN
    DECLARE v_old_price DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT selling_price INTO v_old_price FROM product WHERE product_id = p_product_id;
    UPDATE product SET selling_price = p_new_price WHERE product_id = p_product_id;
    INSERT INTO price_history (product_id, old_price, new_price) VALUES (p_product_id, v_old_price, p_new_price);
    COMMIT;
END$$

--
-- Functions
--
DROP FUNCTION IF EXISTS `fn_get_customer_total`$$
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_get_customer_total` (`p_customer_id` INT) RETURNS DECIMAL(10,2) READS SQL DATA BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_amount), 0) INTO total FROM purchase WHERE customer_id = p_customer_id;
    RETURN total;
END$$

DROP FUNCTION IF EXISTS `fn_get_daily_total`$$
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_get_daily_total` (`p_date` DATE) RETURNS DECIMAL(10,2) READS SQL DATA BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_sales), 0) INTO total FROM sales WHERE sales_date = p_date;
    RETURN total;
END$$

DROP FUNCTION IF EXISTS `fn_get_stock_status`$$
CREATE DEFINER=`root`@`localhost` FUNCTION `fn_get_stock_status` (`p_product_id` INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_general_ci READS SQL DATA BEGIN
    DECLARE qty INT;
    SELECT COALESCE(quantity_on_hand, 0) INTO qty FROM inventory WHERE product_id = p_product_id;
    IF qty = 0 THEN RETURN 'Out of Stock';
    ELSEIF qty < 10 THEN RETURN 'Low Stock';
    ELSE RETURN 'In Stock';
    END IF;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `activity_log`
--

DROP TABLE IF EXISTS `activity_log`;
CREATE TABLE `activity_log` (
  `log_id` int(11) NOT NULL,
  `staff_id` int(11) DEFAULT NULL,
  `action` varchar(100) NOT NULL,
  `details` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `activity_log`
--

INSERT INTO `activity_log` (`log_id`, `staff_id`, `action`, `details`, `created_at`) VALUES
(1, 1, 'NEW_SALE', 'Recorded sale #1 dated 2026-11-26 | Total Sales: 360.00 | Profit: 140.00', '2026-11-26 05:06:45'),
(2, 1, 'NEW_SALE', 'Recorded sale #2 dated 2026-11-26 | Total Sales: 500.00 | Profit: 400.00', '2026-11-26 05:08:24'),
(3, 1, 'NEW_SALE', 'Recorded sale #3 dated 2026-11-26 | Total Sales: 3480.00 | Profit: 1500.00', '2026-11-26 05:30:55'),
(4, 1, 'NEW_SALE', 'Recorded sale #4 dated 2026-11-26 | Total Sales: 10450.00 | Profit: 4000.00', '2026-11-26 05:33:00'),
(5, 1, 'NEW_SALE', 'Recorded sale #5 dated 2026-11-26 | Total Sales: 10450.00 | Profit: 4000.00', '2026-11-26 06:04:08'),
(6, 1, 'NEW_SALE', 'Recorded sale #6 dated 2026-11-26 | Total Sales: 300.00 | Profit: 100.00', '2026-11-26 06:12:44'),
(7, 2, 'NEW_SALE', 'Recorded sale #7 dated 2026-11-26 | Total Sales: 990.00 | Profit: 500.00', '2026-11-26 06:24:05'),
(8, 1, 'NEW_SALE', 'Recorded sale #8 dated 2026-12-06 | Total Sales: 4000.00 | Profit: 1000.00', '2026-12-06 13:03:01'),
(9, 1, 'NEW_SALE', 'Recorded sale #9 dated 2026-12-06 | Total Sales: 4000.00 | Profit: 1000.00', '2026-12-06 13:07:07'),
(10, 1, 'NEW_SALE', 'Recorded sale #10 dated 2026-12-06 | Total Sales: 1044.00 | Profit: 450.00', '2026-12-06 15:01:12'),
(11, 1, 'NEW_SALE', 'Recorded sale #11 dated 2026-12-06 | Total Sales: 1044.00 | Profit: 450.00', '2026-12-06 15:02:25'),
(12, 1, 'NEW_SALE', 'Recorded sale #12 dated 2026-12-06 | Total Sales: 1044.00 | Profit: 450.00', '2026-12-06 15:05:24'),
(13, 1, 'NEW_SALE', 'Recorded sale #13 dated 2026-12-06 | Total Sales: 1394.00 | Profit: 500.00', '2026-12-06 15:05:40'),
(14, 1, 'NEW_SALE', 'Recorded sale #14 dated 2026-12-06 | Total Sales: 1044.00 | Profit: 450.00', '2026-12-06 15:08:32'),
(15, 1, 'NEW_SALE', 'Recorded sale #15 dated 2026-12-06 | Total Sales: 1394.00 | Profit: 500.00', '2026-12-06 15:10:46'),
(16, 1, 'NEW_SALE', 'Recorded sale #16 dated 2026-12-06 | Total Sales: 990.00 | Profit: 500.00', '2026-12-06 15:10:56'),
(17, 1, 'NEW_SALE', 'Recorded sale #17 dated 2026-12-06 | Total Sales: 1044.00 | Profit: 450.00', '2026-12-06 15:14:34'),
(18, 1, 'NEW_SALE', 'Recorded sale #18 dated 2026-12-06 | Total Sales: 750.00 | Profit: 250.00', '2026-12-06 15:28:37'),
(19, 1, 'NEW_SALE', 'Recorded sale #19 dated 2026-12-06 | Total Sales: 990.00 | Profit: 500.00', '2026-12-06 15:29:01'),
(20, 1, 'NEW_SALE', 'Recorded sale #20 dated 2026-12-06 | Total Sales: 449.00 | Profit: 150.00', '2026-12-06 15:29:13'),
(21, 1, 'NEW_SALE', 'Recorded sale #21 dated 2026-12-06 | Total Sales: 1000.00 | Profit: 250.00', '2026-12-06 15:36:11'),
(22, 1, 'NEW_SALE', 'Recorded sale #22 dated 2026-12-06 | Total Sales: 1000.00 | Profit: 250.00', '2026-12-06 15:38:28'),
(23, 1, 'NEW_SALE', 'Recorded sale #23 dated 2026-12-06 | Total Sales: 1050.00 | Profit: 350.00', '2026-12-06 15:38:36'),
(24, 1, 'NEW_SALE', 'Recorded sale #24 dated 2026-12-06 | Total Sales: 150.00 | Profit: 50.00', '2026-12-06 15:48:46'),
(25, 1, 'NEW_SALE', 'Recorded sale #25 dated 2026-12-06 | Total Sales: 198.00 | Profit: 100.00', '2026-12-06 15:49:33'),
(26, 1, 'NEW_SALE', 'Recorded sale #26 dated 2026-12-06 | Total Sales: 99.00 | Profit: 50.00', '2026-12-06 15:49:52'),
(27, 1, 'NEW_SALE', 'Recorded sale #27 dated 2026-12-06 | Total Sales: 200.00 | Profit: 50.00', '2026-12-06 15:53:06'),
(28, 1, 'NEW_SALE', 'Recorded sale #28 dated 2026-12-06 | Total Sales: 200.00 | Profit: 50.00', '2026-12-06 15:53:32'),
(29, 1, 'NEW_SALE', 'Recorded sale #29 dated 2026-12-06 | Total Sales: 990.00 | Profit: 500.00', '2026-12-06 16:01:45'),
(30, 1, 'NEW_SALE', 'Recorded sale #30 dated 2026-12-06 | Total Sales: 4000.00 | Profit: 1000.00', '2026-12-06 16:02:10'),
(31, 1, 'NEW_SALE', 'Recorded sale #31 dated 2026-12-06 | Total Sales: 5049.00 | Profit: 2550.00', '2026-12-06 16:04:52'),
(32, 1, 'NEW_SALE', 'Recorded sale #32 dated 2026-12-06 | Total Sales: 792.00 | Profit: 400.00', '2026-12-06 16:06:36');

-- --------------------------------------------------------

--
-- Table structure for table `customer`
--

DROP TABLE IF EXISTS `customer`;
CREATE TABLE `customer` (
  `customer_id` int(11) NOT NULL,
  `customer_name` varchar(100) NOT NULL,
  `contact_number` varchar(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `customer`
--

INSERT INTO `customer` (`customer_id`, `customer_name`, `contact_number`) VALUES
(1, 'Jhunmark', '12345678911'),
(2, 'Milo', '0591238512'),
(3, 'Tipsy D', '543781239');

-- --------------------------------------------------------

--
-- Table structure for table `deleted_sales_archive`
--

DROP TABLE IF EXISTS `deleted_sales_archive`;
CREATE TABLE `deleted_sales_archive` (
  `archive_id` int(11) NOT NULL,
  `sales_id` int(11) NOT NULL,
  `staff_id` int(11) DEFAULT NULL,
  `sales_date` date DEFAULT NULL,
  `total_sales` decimal(10,2) DEFAULT NULL,
  `total_profit` decimal(10,2) DEFAULT NULL,
  `deleted_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `deleted_sales_archive`
--

INSERT INTO `deleted_sales_archive` (`archive_id`, `sales_id`, `staff_id`, `sales_date`, `total_sales`, `total_profit`, `deleted_at`) VALUES
(1, 2, 1, '2026-11-26', 500.00, 400.00, '2026-11-26 05:12:11'),
(2, 4, 1, '2026-11-26', 10450.00, 4000.00, '2026-11-26 05:34:30'),
(3, 5, 1, '2026-11-26', 10450.00, 4000.00, '2026-11-26 06:04:27'),
(4, 3, 1, '2026-11-26', 3480.00, 1500.00, '2026-11-26 06:09:43'),
(5, 1, 1, '2026-11-26', 360.00, 140.00, '2026-11-26 06:09:46'),
(6, 8, 1, '2026-12-06', 4000.00, 1000.00, '2026-12-06 13:07:25'),
(7, 9, 1, '2026-12-06', 4000.00, 1000.00, '2026-12-06 14:32:35'),
(8, 6, 1, '2026-11-26', 300.00, 100.00, '2026-12-06 14:32:38'),
(9, 11, 1, '2026-12-06', 1044.00, 450.00, '2026-12-06 15:04:44'),
(10, 10, 1, '2026-12-06', 1044.00, 450.00, '2026-12-06 15:05:00'),
(11, 13, 1, '2026-12-06', 1394.00, 500.00, '2026-12-06 15:08:22'),
(12, 12, 1, '2026-12-06', 1044.00, 450.00, '2026-12-06 15:08:25'),
(13, 16, 1, '2026-12-06', 990.00, 500.00, '2026-12-06 15:14:20'),
(14, 15, 1, '2026-12-06', 1394.00, 500.00, '2026-12-06 15:14:23'),
(15, 14, 1, '2026-12-06', 1044.00, 450.00, '2026-12-06 15:14:26'),
(16, 17, 1, '2026-12-06', 1044.00, 450.00, '2026-12-06 15:24:09'),
(17, 21, 1, '2026-12-06', 1000.00, 250.00, '2026-12-06 15:36:23'),
(18, 20, 1, '2026-12-06', 449.00, 150.00, '2026-12-06 15:36:26'),
(19, 19, 1, '2026-12-06', 990.00, 500.00, '2026-12-06 15:36:29'),
(20, 18, 1, '2026-12-06', 750.00, 250.00, '2026-12-06 15:36:32'),
(21, 28, 1, '2026-12-06', 200.00, 50.00, '2026-12-06 16:01:08'),
(22, 27, 1, '2026-12-06', 200.00, 50.00, '2026-12-06 16:01:18'),
(23, 26, 1, '2026-12-06', 99.00, 50.00, '2026-12-06 16:01:21'),
(24, 25, 1, '2026-12-06', 198.00, 100.00, '2026-12-06 16:01:24'),
(25, 24, 1, '2026-12-06', 150.00, 50.00, '2026-12-06 16:01:27'),
(26, 23, 1, '2026-12-06', 1050.00, 350.00, '2026-12-06 16:01:30'),
(27, 22, 1, '2026-12-06', 1000.00, 250.00, '2026-12-06 16:01:33');

-- --------------------------------------------------------

--
-- Table structure for table `inventory`
--

DROP TABLE IF EXISTS `inventory`;
CREATE TABLE `inventory` (
  `inventory_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity_on_hand` int(11) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `inventory`
--

INSERT INTO `inventory` (`inventory_id`, `product_id`, `quantity_on_hand`) VALUES
(1, 1, 0),
(2, 2, 1),
(3, 3, 20);

-- --------------------------------------------------------

--
-- Table structure for table `product`
--

DROP TABLE IF EXISTS `product`;
CREATE TABLE `product` (
  `product_id` int(11) NOT NULL,
  `product_name` varchar(100) NOT NULL,
  `selling_price` decimal(10,2) NOT NULL,
  `cost_price` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `product`
--

INSERT INTO `product` (`product_id`, `product_name`, `selling_price`, `cost_price`) VALUES
(1, 'Fried Rice', 200.00, 150.00),
(2, 'Fried Chicken', 99.00, 49.00),
(3, 'Chicken Adobo', 150.00, 100.00);

-- --------------------------------------------------------

--
-- Table structure for table `purchase`
--

DROP TABLE IF EXISTS `purchase`;
CREATE TABLE `purchase` (
  `purchase_id` int(11) NOT NULL,
  `customer_id` int(11) NOT NULL,
  `staff_id` int(11) NOT NULL,
  `purchase_date` date NOT NULL,
  `total_amount` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `purchase`
--

INSERT INTO `purchase` (`purchase_id`, `customer_id`, `staff_id`, `purchase_date`, `total_amount`) VALUES
(29, 1, 1, '2026-12-06', 990.00),
(30, 1, 1, '2026-12-06', 4000.00),
(31, 2, 1, '2026-12-06', 5049.00),
(32, 2, 1, '2026-12-06', 792.00);

-- --------------------------------------------------------

--
-- Table structure for table `purchase_detail`
--

DROP TABLE IF EXISTS `purchase_detail`;
CREATE TABLE `purchase_detail` (
  `detail_id` int(11) NOT NULL,
  `purchase_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity` int(11) NOT NULL,
  `subtotal` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `purchase_detail`
--

INSERT INTO `purchase_detail` (`detail_id`, `purchase_id`, `product_id`, `quantity`, `subtotal`) VALUES
(41, 29, 2, 10, 990.00),
(42, 30, 1, 20, 4000.00),
(43, 31, 2, 51, 5049.00),
(44, 32, 2, 8, 792.00);

-- --------------------------------------------------------

--
-- Table structure for table `sales`
--

DROP TABLE IF EXISTS `sales`;
CREATE TABLE `sales` (
  `sales_id` int(11) NOT NULL,
  `staff_id` int(11) NOT NULL,
  `sales_date` date NOT NULL,
  `total_sales` decimal(10,2) NOT NULL,
  `total_profit` decimal(10,2) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `sales`
--

INSERT INTO `sales` (`sales_id`, `staff_id`, `sales_date`, `total_sales`, `total_profit`, `created_at`) VALUES
(7, 2, '2026-11-26', 990.00, 500.00, '2026-11-26 06:24:05'),
(29, 1, '2026-12-06', 990.00, 500.00, '2026-12-06 16:01:45'),
(30, 1, '2026-12-06', 4000.00, 1000.00, '2026-12-06 16:02:10'),
(31, 1, '2026-12-06', 5049.00, 2550.00, '2026-12-06 16:04:52'),
(32, 1, '2026-12-06', 792.00, 400.00, '2026-12-06 16:06:36');

--
-- Triggers `sales`
--
DROP TRIGGER IF EXISTS `trg_sales_after_insert`;
DELIMITER $$
CREATE TRIGGER `trg_sales_after_insert` AFTER INSERT ON `sales` FOR EACH ROW BEGIN
    INSERT INTO activity_log (staff_id, action, details)
    VALUES (
        NEW.staff_id,
        'NEW_SALE',
        CONCAT('Recorded sale #', NEW.sales_id,
               ' dated ', NEW.sales_date,
               ' | Total Sales: ', NEW.total_sales,
               ' | Profit: ', NEW.total_profit)
    );
END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `trg_sales_after_update`;
DELIMITER $$
CREATE TRIGGER `trg_sales_after_update` AFTER UPDATE ON `sales` FOR EACH ROW BEGIN
    IF (OLD.total_sales <> NEW.total_sales
        OR OLD.total_profit <> NEW.total_profit) THEN
        INSERT INTO sales_audit
            (sales_id, old_total, new_total, old_profit, new_profit)
        VALUES
            (NEW.sales_id, OLD.total_sales, NEW.total_sales,
                           OLD.total_profit, NEW.total_profit);
    END IF;
END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `trg_sales_before_delete`;
DELIMITER $$
CREATE TRIGGER `trg_sales_before_delete` BEFORE DELETE ON `sales` FOR EACH ROW BEGIN
    INSERT INTO deleted_sales_archive
        (sales_id, staff_id, sales_date, total_sales, total_profit)
    VALUES
        (OLD.sales_id, OLD.staff_id, OLD.sales_date,
         OLD.total_sales, OLD.total_profit);
END
$$
DELIMITER ;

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
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

CREATE DATABASE IF NOT EXISTS lims_karenderia;
USE lims_karenderia;

-- ============================================================
-- 1. TABLES
-- ============================================================
CREATE TABLE staff (
    staff_id   INT AUTO_INCREMENT PRIMARY KEY,
    full_name  VARCHAR(100) NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE,
    password   VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE customer (
    customer_id    INT AUTO_INCREMENT PRIMARY KEY,
    customer_name  VARCHAR(100) NOT NULL,
    contact_number VARCHAR(20) NOT NULL
);

CREATE TABLE product (
    product_id    INT AUTO_INCREMENT PRIMARY KEY,
    product_name  VARCHAR(100) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,
    cost_price    DECIMAL(10,2) NOT NULL
);

CREATE TABLE inventory (
    inventory_id     INT AUTO_INCREMENT PRIMARY KEY,
    product_id       INT NOT NULL,
    quantity_on_hand INT NOT NULL DEFAULT 0,
    FOREIGN KEY (product_id) REFERENCES product(product_id) ON DELETE CASCADE
);

CREATE TABLE purchase (
    purchase_id   INT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT NOT NULL,
    staff_id      INT NOT NULL,
    purchase_date DATE NOT NULL,
    total_amount  DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id),
    FOREIGN KEY (staff_id)    REFERENCES staff(staff_id)
);

CREATE TABLE purchase_detail (
    detail_id   INT AUTO_INCREMENT PRIMARY KEY,
    purchase_id INT NOT NULL,
    product_id  INT NOT NULL,
    quantity    INT NOT NULL,
    subtotal    DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (purchase_id) REFERENCES purchase(purchase_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id)  REFERENCES product(product_id)
);

CREATE TABLE sales (
    sales_id     INT AUTO_INCREMENT PRIMARY KEY,
    staff_id     INT NOT NULL,
    sales_date   DATE NOT NULL,
    total_sales  DECIMAL(10,2) NOT NULL,
    total_profit DECIMAL(10,2) NOT NULL,
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
);

CREATE TABLE sales_line_item (
    line_item_id     INT AUTO_INCREMENT PRIMARY KEY,
    sales_id         INT NOT NULL,
    dish_name        VARCHAR(100) NOT NULL,
    capital_per_dish DECIMAL(10,2) NOT NULL,
    price_per_order  DECIMAL(10,2) NOT NULL,
    quantity_sold    INT NOT NULL,
    line_capital     DECIMAL(10,2) NOT NULL,
    line_sales       DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (sales_id) REFERENCES sales(sales_id) ON DELETE CASCADE
);

-- Support tables for Triggers
CREATE TABLE activity_log (
    log_id     INT AUTO_INCREMENT PRIMARY KEY,
    staff_id   INT,
    action     VARCHAR(100) NOT NULL,
    details    TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE sales_audit (
    audit_id       INT AUTO_INCREMENT PRIMARY KEY,
    sales_id       INT NOT NULL,
    old_total      DECIMAL(10,2),
    new_total      DECIMAL(10,2),
    old_profit     DECIMAL(10,2),
    new_profit     DECIMAL(10,2),
    changed_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE deleted_sales_archive (
    archive_id    INT AUTO_INCREMENT PRIMARY KEY,
    sales_id      INT NOT NULL,
    staff_id      INT,
    sales_date    DATE,
    total_sales   DECIMAL(10,2),
    total_profit  DECIMAL(10,2),
    deleted_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE price_history (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- 2. TRIGGERS (3)
-- ============================================================
DELIMITER $$
CREATE TRIGGER trg_sales_after_insert
AFTER INSERT ON sales FOR EACH ROW
BEGIN
    INSERT INTO activity_log (staff_id, action, details)
    VALUES (NEW.staff_id, 'NEW_SALE', CONCAT('Recorded sale #', NEW.sales_id, ' | Total: ', NEW.total_sales));
END$$

CREATE TRIGGER trg_sales_after_update
AFTER UPDATE ON sales FOR EACH ROW
BEGIN
    IF (OLD.total_sales <> NEW.total_sales OR OLD.total_profit <> NEW.total_profit) THEN
        INSERT INTO sales_audit (sales_id, old_total, new_total, old_profit, new_profit)
        VALUES (NEW.sales_id, OLD.total_sales, NEW.total_sales, OLD.total_profit, NEW.total_profit);
    END IF;
END$$

CREATE TRIGGER trg_sales_before_delete
BEFORE DELETE ON sales FOR EACH ROW
BEGIN
    INSERT INTO deleted_sales_archive (sales_id, staff_id, sales_date, total_sales, total_profit)
    VALUES (OLD.sales_id, OLD.staff_id, OLD.sales_date, OLD.total_sales, OLD.total_profit);
END$$
DELIMITER ;

-- ============================================================
-- 3. FUNCTIONS (3)
-- ============================================================
DELIMITER $$
CREATE FUNCTION fn_get_daily_total(p_date DATE) RETURNS DECIMAL(10,2) READS SQL DATA
BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_sales), 0) INTO total FROM sales WHERE sales_date = p_date;
    RETURN total;
END$$

CREATE FUNCTION fn_get_stock_status(p_product_id INT) RETURNS VARCHAR(20) READS SQL DATA
BEGIN
    DECLARE qty INT;
    SELECT COALESCE(quantity_on_hand, 0) INTO qty FROM inventory WHERE product_id = p_product_id;
    IF qty = 0 THEN RETURN 'Out of Stock';
    ELSEIF qty < 10 THEN RETURN 'Low Stock';
    ELSE RETURN 'In Stock';
    END IF;
END$$

CREATE FUNCTION fn_get_customer_total(p_customer_id INT) RETURNS DECIMAL(10,2) READS SQL DATA
BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT COALESCE(SUM(total_amount), 0) INTO total FROM purchase WHERE customer_id = p_customer_id;
    RETURN total;
END$$
DELIMITER ;

-- ============================================================
-- 4. STORED PROCEDURES (3)
-- ============================================================
DELIMITER $$
CREATE PROCEDURE sp_restock_product(IN p_product_id INT, IN p_qty INT)
BEGIN
    UPDATE inventory SET quantity_on_hand = quantity_on_hand + p_qty WHERE product_id = p_product_id;
END$$

CREATE PROCEDURE sp_generate_daily_report(IN p_date DATE)
BEGIN
    SELECT s.sales_id, s.total_sales, s.total_profit, 
           (SELECT COUNT(*) FROM sales_line_item li WHERE li.sales_id = s.sales_id) as items
    FROM sales s WHERE s.sales_date = p_date;
END$$

CREATE PROCEDURE sp_process_order(
    IN p_customer_id INT, IN p_staff_id INT, IN p_date DATE, 
    IN p_product_id INT, IN p_qty INT, IN p_price DECIMAL(10,2)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_purchase_id INT;
    START TRANSACTION;
    SELECT quantity_on_hand INTO v_stock FROM inventory WHERE product_id = p_product_id FOR UPDATE;
    IF v_stock >= p_qty THEN
        INSERT INTO purchase (customer_id, staff_id, purchase_date, total_amount) 
        VALUES (p_customer_id, p_staff_id, p_date, (p_qty * p_price));
        SET v_purchase_id = LAST_INSERT_ID();
        INSERT INTO purchase_detail (purchase_id, product_id, quantity, subtotal) 
        VALUES (v_purchase_id, p_product_id, p_qty, (p_qty * p_price));
        UPDATE inventory SET quantity_on_hand = quantity_on_hand - p_qty WHERE product_id = p_product_id;
        COMMIT;
    ELSE
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock available.';
    END IF;
END$$
DELIMITER ;

-- ============================================================
-- 5. TRANSACTIONS (3 - via Procedures)
-- ============================================================
DELIMITER $$
CREATE PROCEDURE txn_save_daily_entry(IN p_staff_id INT, IN p_date DATE, IN p_total_sales DECIMAL(10,2), IN p_total_profit DECIMAL(10,2))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    INSERT INTO sales (staff_id, sales_date, total_sales, total_profit) VALUES (p_staff_id, p_date, p_total_sales, p_total_profit);
    COMMIT;
END$$

CREATE PROCEDURE txn_update_product_price(IN p_product_id INT, IN p_new_price DECIMAL(10,2))
BEGIN
    DECLARE v_old_price DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT selling_price INTO v_old_price FROM product WHERE product_id = p_product_id;
    UPDATE product SET selling_price = p_new_price WHERE product_id = p_product_id;
    INSERT INTO price_history (product_id, old_price, new_price) VALUES (p_product_id, v_old_price, p_new_price);
    COMMIT;
END$$

CREATE PROCEDURE txn_delete_order(IN p_purchase_id INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    UPDATE inventory i JOIN purchase_detail pd ON i.product_id = pd.product_id
    SET i.quantity_on_hand = i.quantity_on_hand + pd.quantity WHERE pd.purchase_id = p_purchase_id;
    DELETE FROM purchase WHERE purchase_id = p_purchase_id;
    COMMIT;
END$$
DELIMITER ;

-- Sample Data
INSERT INTO staff (full_name, email, password) VALUES 
('John Ericson Lim', 'owner@lims.com', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi'); -- password
INSERT INTO customer (customer_name, contact_number) VALUES ('Juan Dela Cruz', '09171234567'), ('Maria Clara', '09187654321');
INSERT INTO product (product_name, selling_price, cost_price) VALUES ('Fried Chicken', 99.00, 49.00), ('Fried Rice', 50.00, 20.00);
INSERT INTO inventory (product_id, quantity_on_hand) VALUES (1, 50), (2, 100);
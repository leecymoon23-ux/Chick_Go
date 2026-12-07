
-- =====================================================
-- CHICK GO
-- WEB-BASED FRIED CHICKEN ORDERING SYSTEM
-- DATABASE: chickgo_db
-- =====================================================

CREATE DATABASE IF NOT EXISTS chickgo_db;

USE chickgo_db;

-- =====================================================
-- TABLE 1: ADMINS
-- Stores administrator account information
-- =====================================================

CREATE TABLE IF NOT EXISTS admins (
    admin_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    fullname VARCHAR(100) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- TABLE 2: CUSTOMERS
-- Stores registered customer information
-- =====================================================

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    fullname VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    username VARCHAR(50) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- TABLE 3: CATEGORIES
-- Stores product categories
-- =====================================================

CREATE TABLE IF NOT EXISTS categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT
);

-- =====================================================
-- TABLE 4: PRODUCTS
-- Stores available food, drinks, and add-ons
-- =====================================================

CREATE TABLE IF NOT EXISTS products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    category_id INT NOT NULL,
    product_name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    image VARCHAR(255),
    status ENUM('active', 'inactive') DEFAULT 'active',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_products_categories
        FOREIGN KEY (category_id)
        REFERENCES categories(category_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_product_price
        CHECK (price >= 0)
);

-- =====================================================
-- TABLE 5: ORDERS
-- Stores customer order information
-- =====================================================

CREATE TABLE IF NOT EXISTS orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_number VARCHAR(50) NOT NULL UNIQUE,
    delivery_address TEXT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,

    payment_method ENUM(
        'Cash on Delivery',
        'GCash',
        'Cash on Pick-up'
    ) NOT NULL,

    order_status ENUM(
        'Pending',
        'Preparing',
        'Out for Delivery',
        'Delivered',
        'Cancelled'
    ) DEFAULT 'Pending',

    order_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_orders_customers
        FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_order_total
        CHECK (total_amount >= 0)
);

-- =====================================================
-- TABLE 6: ORDER_ITEMS
-- Stores individual products in each order
-- =====================================================

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    product_name VARCHAR(100) NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,

    CONSTRAINT fk_order_items_orders
        FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,

    CONSTRAINT fk_order_items_products
        FOREIGN KEY (product_id)
        REFERENCES products(product_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_item_quantity
        CHECK (quantity > 0),

    CONSTRAINT chk_item_price
        CHECK (unit_price >= 0 AND subtotal >= 0)
);

-- =====================================================
-- TABLE 7: PAYMENTS
-- Stores payment transaction information
-- =====================================================

CREATE TABLE IF NOT EXISTS payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    payment_reference VARCHAR(100),
    amount DECIMAL(10,2) NOT NULL,

    payment_method ENUM(
        'Cash on Delivery',
        'GCash',
        'Cash on Pick-up'
    ) NOT NULL,

    payment_status ENUM(
        'Pending',
        'Paid',
        'Failed',
        'Refunded'
    ) DEFAULT 'Pending',

    payment_date DATETIME,

    CONSTRAINT fk_payments_orders
        FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_payment_amount
        CHECK (amount >= 0),

    INDEX idx_payment_order (order_id)
);

-- =====================================================
-- TABLE 8: INVENTORY_MOVEMENTS
-- Records product stock changes
-- =====================================================

CREATE TABLE IF NOT EXISTS inventory_movements (
    movement_id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    quantity_change INT NOT NULL,

    movement_type ENUM(
        'Stock In',
        'Stock Out',
        'Adjustment'
    ) NOT NULL,

    movement_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_inventory_products
        FOREIGN KEY (product_id)
        REFERENCES products(product_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
);

-- =====================================================
-- INITIAL DATA: PRODUCT CATEGORIES
-- =====================================================

INSERT IGNORE INTO categories (category_name, description)
VALUES
('Food', 'Fried chicken products'),
('Drinks', 'Available beverages'),
('Add-ons', 'Additional food items');

-- =====================================================
-- INITIAL DATA: CHICK GO PRODUCTS
-- =====================================================

INSERT INTO products
(category_id, product_name, price, image, status)
SELECT
    c.category_id,
    p.product_name,
    p.price,
    p.image,
    'active'
FROM (
    SELECT 'Food' AS category_name,
           'Original Crispy' AS product_name,
           120.00 AS price,
           'images/original-crispy.jpg' AS image

    UNION ALL

    SELECT 'Food', 'Spicy Crispy',
           130.00, 'images/spicy-crispy.jpg'

    UNION ALL

    SELECT 'Food', 'Smoky BBQ',
           130.00, 'images/smoky-bbq.jpg'

    UNION ALL

    SELECT 'Food', 'Honey Butter',
           135.00, 'images/honey-butter.jpg'

    UNION ALL

    SELECT 'Food', 'Garlic Parmesan',
           135.00, 'images/garlic-parmesan.jpg'

    UNION ALL

    SELECT 'Drinks', 'Ice Tea',
           50.00, 'images/ice-tea.jpg'

    UNION ALL

    SELECT 'Drinks', 'Coke',
           45.00, 'images/coke.jpg'

    UNION ALL

    SELECT 'Add-ons', 'Fries',
           80.00, 'images/fries.jpg'

) AS p

INNER JOIN categories c
    ON c.category_name = p.category_name

WHERE NOT EXISTS (
    SELECT 1
    FROM products existing
    WHERE existing.product_name = p.product_name
);

-- =====================================================
-- INDEXES FOR FASTER DATA RETRIEVAL
-- =====================================================

CREATE INDEX idx_products_category
ON products(category_id);

CREATE INDEX idx_orders_customer
ON orders(customer_id);

CREATE INDEX idx_orders_status
ON orders(order_status);

CREATE INDEX idx_orders_date
ON orders(order_date);

CREATE INDEX idx_order_items_order
ON order_items(order_id);

CREATE INDEX idx_order_items_product
ON order_items(product_id);

CREATE INDEX idx_inventory_product
ON inventory_movements(product_id);

-- =====================================================
-- END OF CHICK GO DATABASE
-- =====================================================

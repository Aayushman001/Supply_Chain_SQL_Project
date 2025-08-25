
DROP TABLE IF EXISTS Transactions;
DROP TABLE IF EXISTS Inventory;
DROP TABLE IF EXISTS Products;



CREATE TABLE Products (
    product_id   INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category     VARCHAR(50)  NOT NULL
) ENGINE=InnoDB;

CREATE TABLE Inventory (
    product_id     INT NOT NULL,
    warehouse_id   INT NOT NULL,
    stock_quantity INT NOT NULL,
    last_updated   DATE NOT NULL,
    PRIMARY KEY (product_id, warehouse_id),
    FOREIGN KEY (product_id) REFERENCES Products(product_id)
) ENGINE=InnoDB;

CREATE TABLE Transactions (
    transaction_id   INT PRIMARY KEY AUTO_INCREMENT,
    product_id       INT NOT NULL,
    customer_id      INT NOT NULL,
    transaction_date DATE NOT NULL,
    quantity         INT NOT NULL,
    FOREIGN KEY (product_id) REFERENCES Products(product_id)
) ENGINE=InnoDB;


INSERT INTO Products (product_id, product_name, category) VALUES
(1, 'Mobile A',     'Electronics'),
(2, 'Headphones B', 'Electronics'),
(3, 'Shampoo C',    'FMCG'),
(4, 'Biscuits D',   'FMCG'),
(5, 'Shoes E',      'Fashion');

INSERT INTO Inventory (product_id, warehouse_id, stock_quantity, last_updated) VALUES
(1, 101, 500, '2025-08-20'),
(2, 101, 300, '2025-08-20'),
(3, 101,  50, '2025-08-20'),
(4, 101,  20, '2025-08-20'),
(5, 101, 100, '2025-08-20');

-- Sample Transactions
INSERT INTO Transactions (product_id, customer_id, transaction_date, quantity) VALUES
(1, 201, '2025-08-10', 1),
(2, 201, '2025-08-10', 1),
(3, 202, '2025-08-11', 2),
(4, 202, '2025-08-11', 1),
(1, 203, '2025-08-15', 1),
(2, 203, '2025-08-15', 1),
(3, 204, '2025-08-17', 1),
(4, 204, '2025-08-17', 2),
(5, 205, '2025-08-18', 1),
(3, 206, '2025-08-19', 3),
(4, 206, '2025-08-19', 2),
(3, 207, '2025-08-20', 2),

(3, 208, '2025-08-21', 5),
(3, 209, '2025-08-22', 6),
(3, 210, '2025-08-23', 4);


SELECT 
    t1.product_id AS product_1,
    t2.product_id AS product_2,
    COUNT(*)      AS co_purchase_count
FROM Transactions t1
JOIN Transactions t2
      ON t1.customer_id = t2.customer_id
     AND t1.transaction_date = t2.transaction_date
     AND t1.product_id < t2.product_id
GROUP BY t1.product_id, t2.product_id
ORDER BY co_purchase_count DESC;

--  High-Risk SKUs 
SELECT 
    p.product_name,
    i.stock_quantity,
    COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END), 0) AS total_sales_last_30_days
FROM Products p
JOIN Inventory i ON p.product_id = i.product_id
LEFT JOIN Transactions t ON p.product_id = t.product_id
GROUP BY p.product_id, p.product_name, i.stock_quantity
HAVING i.stock_quantity < (COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END), 0) * 2)
   AND COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END), 0) > 0
ORDER BY total_sales_last_30_days DESC;

-- KPI Report: Category-wise Sales
SELECT 
    p.category,
    p.product_name,
    SUM(t.quantity) AS total_sales
FROM Products p
LEFT JOIN Transactions t ON p.product_id = t.product_id
GROUP BY p.category, p.product_name
ORDER BY total_sales DESC;

-- (D) Stockout Alert Feed
SELECT
    p.product_name,
    i.stock_quantity,
    COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 14 DAY) THEN t.quantity END), 0) AS sales_14d,
    CASE 
        WHEN i.stock_quantity < COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 14 DAY) THEN t.quantity END), 0)
        THEN '⚠️ ALERT: Risk of Stockout'
        ELSE 'OK'
    END AS status
FROM Products p
JOIN Inventory i ON p.product_id = i.product_id
LEFT JOIN Transactions t ON p.product_id = t.product_id
GROUP BY p.product_name, i.stock_quantity
ORDER BY status DESC, sales_14d DESC;


SELECT
    p.product_name,
    COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) THEN t.quantity END),0)  AS sales_last_7d,
    COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END),0) AS sales_last_30d,
    CASE
        WHEN COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END),0) > 0
         AND COALESCE(SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) THEN t.quantity END),0) >= 
             2 * (SUM(CASE WHEN t.transaction_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN t.quantity END)/30*7)
        THEN '⚠️ Demand Spike Detected'
        ELSE 'Normal'
    END AS demand_status
FROM Products p
LEFT JOIN Transactions t ON p.product_id = t.product_id
GROUP BY p.product_name;

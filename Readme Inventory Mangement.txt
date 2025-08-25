# Supply Chain Demand & Inventory Analytics (SQL Project)

## Project Overview
This project is focused on applying SQL to a **supply chain and inventory management scenario**.  
The idea is to build a small but scalable database, fill it with sample data, and then run analytics queries to answer business-style questions like:
- Which products are often purchased together?  
- Which SKUs are most at risk of stockouts?  
- How can we prioritize replenishment?  

I also created a simple custom metric called **Stock Risk Index (SRI)** to highlight vulnerable products.

---

## Database Design
The project contains three main tables:
1. Products– stores product details (id, name, category, price).  
2. Transactions– stores customer purchases (transaction id, product id, date, quantity).  
3. Inventory – stores stock levels for each product.  

The schema is normalized to avoid redundancy and support analytics queries.

---

## Key Features
- Find co-purchase patterns using `SELF JOIN`.  
- Track stock levels and identify products going below a threshold.  
- Compute a Stock Risk Index (SRI) = frequency of stockouts × demand factor.  
- Queries are written to be extendable for larger datasets.  

---

## How to Run
1. Create a new database:
   ```sql
   CREATE DATABASE supply_chain;
   USE supply_chain;

#Products Purchased Together
2.SELECT t1.product_id, t2.product_id, COUNT(*) AS co_purchase_count
FROM Transactions t1
JOIN Transactions t2 
  ON t1.transaction_id = t2.transaction_id 
 AND t1.product_id < t2.product_id
GROUP BY t1.product_id, t2.product_id
ORDER BY co_purchase_count DESC;

#Product at Risk of Stockout
3.SELECT product_id, MIN(stock_level) AS min_stock
FROM Inventory
GROUP BY product_id
HAVING min_stock < 10;

#Stock Risk Index
4.SELECT t.product_id,
       (SUM(quantity) / COUNT(DISTINCT transaction_id)) *
       (CASE WHEN MIN(stock_level) < 10 THEN 2 ELSE 1 END) AS stock_risk_index
FROM Transactions t
JOIN Inventory i ON t.product_id = i.product_id
GROUP BY t.product_id
ORDER BY stock_risk_index DESC;

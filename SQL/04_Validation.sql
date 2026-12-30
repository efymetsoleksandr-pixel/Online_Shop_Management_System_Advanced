/* Online Shop Management System
   Перевірки даних і структури бази SQL Server.
   Запити нижче лише читають дані.
   У SSMS можна виділити потрібний розділ і натиснути Execute.
   Спочатку виконай USE і GO, щоб вибрати потрібну базу.
*/
USE [Online_Shop_Management_System];
GO

-- 1. Кількість записів у таблицях
-- COUNT(*) рахує всі рядки таблиці.
-- UNION ALL збирає результати в одну таблицю і зберігає всі рядки.
-- Порівняй Total_Rows з кількістю записів, яку очікуєш після імпорту.
SELECT 'customers' AS Table_Name, COUNT(*) AS Total_Rows FROM dbo.customers
UNION ALL SELECT 'regions', COUNT(*) FROM dbo.regions
UNION ALL SELECT 'categories', COUNT(*) FROM dbo.categories
UNION ALL SELECT 'products', COUNT(*) FROM dbo.products
UNION ALL SELECT 'orders', COUNT(*) FROM dbo.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM dbo.order_items
UNION ALL SELECT 'payments', COUNT(*) FROM dbo.payments
UNION ALL SELECT 'deliveries', COUNT(*) FROM dbo.deliveries
UNION ALL SELECT 'couriers', COUNT(*) FROM dbo.couriers;

-- 2. Первинні ключі
-- Системні подання показують, які колонки входять до первинного ключа.
-- JOIN зіставляє обмеження з колонками його індексу.
-- key_ordinal > 0 залишає колонки ключа. Для складеного ключа буде кілька рядків.
SELECT OBJECT_SCHEMA_NAME(k.parent_object_id) AS Schema_Name,
       OBJECT_NAME(k.parent_object_id) AS Table_Name,
       k.name AS Primary_Key_Name,
       COL_NAME(ic.object_id, ic.column_id) AS Column_Name
FROM sys.key_constraints k
JOIN sys.index_columns ic
  ON ic.object_id = k.parent_object_id
 AND ic.index_id = k.unique_index_id
WHERE k.type = 'PK' AND ic.key_ordinal > 0
ORDER BY Schema_Name, Table_Name, ic.key_ordinal;

-- 3. Зовнішні ключі та їхній стан
-- Кожен рядок показує колонку і відповідну колонку батьківської таблиці.
-- is_disabled = 0 означає, що обмеження увімкнене.
-- is_not_trusted = 0 означає, що SQL Server вважає обмеження перевіреним.
SELECT fk.name AS Foreign_Key_Name,
       OBJECT_NAME(fk.parent_object_id) AS Table_Name,
       COL_NAME(fkc.parent_object_id, fkc.parent_column_id) AS Column_Name,
       OBJECT_NAME(fk.referenced_object_id) AS Referenced_Table,
       COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id) AS Referenced_Column,
       fk.is_disabled, fk.is_not_trusted
FROM sys.foreign_keys fk
JOIN sys.foreign_key_columns fkc ON fk.object_id = fkc.constraint_object_id
ORDER BY Table_Name, Foreign_Key_Name, fkc.constraint_column_id;

-- 4. Посилання на відсутні записи
-- NOT EXISTS шукає рядки, для яких немає відповідного ID в іншій таблиці.
-- Наприклад, Region_ID кур'єра має існувати в regions.
-- NULL пропускаються. Missing_Rows має дорівнювати 0 для кожного зв'язку.
-- Якщо NULL теж заборонений за правилами проєкту, перевір його окремо.
SELECT 'couriers.Region_ID' AS Link_Name, COUNT(*) AS Missing_Rows
FROM dbo.couriers c WHERE c.Region_ID IS NOT NULL
AND NOT EXISTS (SELECT 1 FROM dbo.regions r WHERE r.Region_ID = c.Region_ID)
UNION ALL SELECT 'customers.Region_ID', COUNT(*) FROM dbo.customers c
WHERE c.Region_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.regions r WHERE r.Region_ID = c.Region_ID)
UNION ALL SELECT 'products.Category_ID', COUNT(*) FROM dbo.products p
WHERE p.Category_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.categories c WHERE c.category_id = p.Category_ID)
UNION ALL SELECT 'orders.Customer_ID', COUNT(*) FROM dbo.orders o
WHERE o.Customer_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.customers c WHERE c.Customer_ID = o.Customer_ID)
UNION ALL SELECT 'orders.Shipping_Region_ID', COUNT(*) FROM dbo.orders o
WHERE o.Shipping_Region_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.regions r WHERE r.Region_ID = o.Shipping_Region_ID)
UNION ALL SELECT 'order_items.Order_ID', COUNT(*) FROM dbo.order_items i
WHERE i.Order_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.orders o WHERE o.Order_ID = i.Order_ID)
UNION ALL SELECT 'order_items.Product_ID', COUNT(*) FROM dbo.order_items i
WHERE i.Product_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.products p WHERE p.Product_ID = i.Product_ID)
UNION ALL SELECT 'payments.Order_ID', COUNT(*) FROM dbo.payments p
WHERE p.Order_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.orders o WHERE o.Order_ID = p.Order_ID)
UNION ALL SELECT 'deliveries.Order_ID', COUNT(*) FROM dbo.deliveries d
WHERE d.Order_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.orders o WHERE o.Order_ID = d.Order_ID)
UNION ALL SELECT 'deliveries.Courier_ID', COUNT(*) FROM dbo.deliveries d
WHERE d.Courier_ID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.couriers c WHERE c.Courier_ID = d.Courier_ID);

-- 5. Типи грошових колонок
-- DATA_TYPE показує тип, NUMERIC_PRECISION — загальну кількість цифр,
-- NUMERIC_SCALE — кількість цифр після крапки.
-- Для наших сум очікуємо decimal(18,2). IS_NULLABLE = NO забороняє NULL.
-- Шаблон [_] у LIKE означає звичайний символ підкреслення.
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, NUMERIC_PRECISION, NUMERIC_SCALE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND COLUMN_NAME LIKE '%[_]UAH'
ORDER BY TABLE_NAME, COLUMN_NAME;

-- 6. Перевірка розрахунків замовлення
-- Line totals: сума позиції = ціна за одиницю * кількість.
-- Order totals: підсумок = сума товарів - знижка + доставка.
-- Order subtotals: сума товарів замовлення = сума його позицій.
-- SUM підсумовує позиції за Order_ID, LEFT JOIN також знаходить замовлення без позицій.
-- Знижка тут є сумою у гривнях. Очікуємо Error_Count = 0.
SELECT 'Line totals' AS Check_Name, COUNT(*) AS Error_Count
FROM dbo.order_items WHERE Line_Total_UAH <> Unit_Price_UAH * Quantity
UNION ALL SELECT 'Order totals', COUNT(*) FROM dbo.orders
WHERE Total_Amount_UAH <> Subtotal_UAH - Discount_UAH + Shipping_Cost_UAH
UNION ALL SELECT 'Order subtotals', COUNT(*) FROM dbo.orders o
LEFT JOIN (SELECT Order_ID, SUM(Line_Total_UAH) AS Items_Total
           FROM dbo.order_items GROUP BY Order_ID) i ON o.Order_ID = i.Order_ID
WHERE i.Order_ID IS NULL OR o.Subtotal_UAH <> i.Items_Total;

-- 7. Допустимі ціни, суми та кількості
-- Рахуємо від'ємні суми, недодатну кількість у замовленні
-- та знижки, які перевищують суму товарів. Очікуємо Error_Count = 0.
-- Порівняння з числами не виявляє NULL.
-- Для tinyint від'ємні значення неможливі за самим типом даних.
SELECT 'Product prices' AS Check_Name, COUNT(*) AS Error_Count
FROM dbo.products WHERE Unit_Price_UAH < 0
UNION ALL SELECT 'Stock quantity', COUNT(*) FROM dbo.products WHERE Stock_Quantity < 0
UNION ALL SELECT 'Order quantity', COUNT(*) FROM dbo.order_items WHERE Quantity <= 0
UNION ALL SELECT 'Item prices', COUNT(*) FROM dbo.order_items WHERE Unit_Price_UAH < 0
UNION ALL SELECT 'Order amounts', COUNT(*) FROM dbo.orders
WHERE Subtotal_UAH < 0 OR Discount_UAH < 0 OR Shipping_Cost_UAH < 0
   OR Total_Amount_UAH < 0 OR Discount_UAH > Subtotal_UAH
UNION ALL SELECT 'Payment amounts', COUNT(*) FROM dbo.payments WHERE Amount_UAH < 0
UNION ALL SELECT 'Delivery costs', COUNT(*) FROM dbo.deliveries WHERE Delivery_Cost_UAH < 0;

-- 8. Обмеження CHECK
-- Показує назви обмежень і їхній стан.
-- Для активних і перевірених обмежень очікуємо is_disabled = 0
-- та is_not_trusted = 0.
SELECT OBJECT_NAME(parent_object_id) AS Table_Name, name AS Constraint_Name,
       is_disabled, is_not_trusted
FROM sys.check_constraints ORDER BY Table_Name, Constraint_Name;

-- 9. Індекси проєкту
-- Перевіряємо наявність індексів за назвами.
-- is_disabled = 0 означає, що індекс активний.
SELECT OBJECT_NAME(i.object_id) AS Table_Name, i.name AS Index_Name, i.is_disabled
FROM sys.indexes i
WHERE i.name IN (
 'IX_couriers_Region_ID', 'IX_customers_Region_ID',
 'IX_deliveries_Courier_ID', 'IX_deliveries_Order_ID',
 'IX_order_items_Order_ID', 'IX_order_items_Product_ID',
 'IX_orders_Customer_ID', 'IX_orders_Shipping_Region_ID',
 'IX_payments_Order_ID', 'IX_products_Category_ID')
ORDER BY Table_Name, Index_Name;

-- 10. Підсумок структури бази
-- COUNT(*) рахує об'єкти в системних поданнях SQL Server.
-- Для Views і Stored Procedures вибрано назви об'єктів нашого проєкту.
-- В останньому рядку очікуємо 0 вимкнених або неперевірених обмежень.
SELECT 'Tables' AS Object_Type, COUNT(*) AS Total FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo')
UNION ALL SELECT 'Primary Keys', COUNT(*) FROM sys.key_constraints WHERE type = 'PK'
UNION ALL SELECT 'Foreign Keys', COUNT(*) FROM sys.foreign_keys
UNION ALL SELECT 'Check Constraints', COUNT(*) FROM sys.check_constraints
UNION ALL SELECT 'Views', COUNT(*) FROM sys.views WHERE schema_id = SCHEMA_ID('dbo') AND name IN (
 'vw_OrderDetails', 'vw_MonthlySales', 'vw_ProductPopularity', 'vw_CustomerAnalytics',
 'vw_Inventory', 'vw_PaymentSummary', 'vw_DeliverySummary')
UNION ALL SELECT 'Stored Procedures', COUNT(*) FROM sys.procedures WHERE schema_id = SCHEMA_ID('dbo') AND name IN (
 'usp_GetOrderDetails', 'usp_GetCustomerOrders', 'usp_SearchProducts', 'usp_UpdateOrderStatus')
UNION ALL SELECT 'Disabled or Untrusted Constraints', COUNT(*) FROM (
 SELECT object_id FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1
 UNION ALL SELECT object_id FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1
) AS Problems;

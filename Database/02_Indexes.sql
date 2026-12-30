/* Додаткові індекси для зв’язків між таблицями.
   Виконай після 01_Database_Schema.sql у базі Online_Shop_Management_System.
   Наявні індекси з цими назвами пропускаються.
*/
USE [Online_Shop_Management_System];
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.couriers') AND name = N'IX_couriers_Region_ID'
    )
        CREATE INDEX [IX_couriers_Region_ID] ON dbo.[couriers] ([Region_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.customers') AND name = N'IX_customers_Region_ID'
    )
        CREATE INDEX [IX_customers_Region_ID] ON dbo.[customers] ([Region_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.deliveries') AND name = N'IX_deliveries_Courier_ID'
    )
        CREATE INDEX [IX_deliveries_Courier_ID] ON dbo.[deliveries] ([Courier_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.deliveries') AND name = N'IX_deliveries_Order_ID'
    )
        CREATE INDEX [IX_deliveries_Order_ID] ON dbo.[deliveries] ([Order_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.order_items') AND name = N'IX_order_items_Order_ID'
    )
        CREATE INDEX [IX_order_items_Order_ID] ON dbo.[order_items] ([Order_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.order_items') AND name = N'IX_order_items_Product_ID'
    )
        CREATE INDEX [IX_order_items_Product_ID] ON dbo.[order_items] ([Product_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.orders') AND name = N'IX_orders_Customer_ID'
    )
        CREATE INDEX [IX_orders_Customer_ID] ON dbo.[orders] ([Customer_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.orders') AND name = N'IX_orders_Shipping_Region_ID'
    )
        CREATE INDEX [IX_orders_Shipping_Region_ID] ON dbo.[orders] ([Shipping_Region_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.payments') AND name = N'IX_payments_Order_ID'
    )
        CREATE INDEX [IX_payments_Order_ID] ON dbo.[payments] ([Order_ID]);

    IF NOT EXISTS (
        SELECT 1 FROM sys.indexes
        WHERE object_id = OBJECT_ID(N'dbo.products') AND name = N'IX_products_Category_ID'
    )
        CREATE INDEX [IX_products_Category_ID] ON dbo.[products] ([Category_ID]);

    COMMIT TRANSACTION;
    PRINT N'Перевірку та створення індексів завершено.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

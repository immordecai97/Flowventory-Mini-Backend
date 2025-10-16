-- CREATE SCHEMA IF NOT EXISTS catalog; -- (Catalogo de productos)
--CREATE SCHEMA IF NOT EXISTS inventory;	-- (Gestión de stock con historial)
CREATE SCHEMA IF NOT EXISTS sales;		-- (Ventas, apartados, cambios)
CREATE SCHEMA IF NOT EXISTS financial;	-- (Pagos, cuotas, señas)


CREATE TABLE IF NOT EXISTS catalog.products (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	sku VARCHAR(100) NOT NULL UNIQUE,
	name VARCHAR(255) NOT NULL UNIQUE,
	description TEXT,
	--quantity INT NOT NULL CHECK (quantity >= 0),
	cost DECIMAL(10, 2) NOT NULL CHECK (cost >= 0),
	price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
	--stock INT NOT NULL CHECK (stock >= 0),
	created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	profit_margin DECIMAL(10, 2) GENERATED ALWAYS AS (price - cost) STORED,
	CONSTRAINT valid_pricing CHECK (price >= cost)
);

-- CREAR TABLA DE STOCK
CREATE TABLE inventory.stock (
    product_id UUID PRIMARY KEY REFERENCES catalog.products(id),
    -- ON DELETE CASCADE, -- TE FALTÓ PONER ESTO!!!
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ELIMINAR TABLA
 DROP TABLE IF EXISTS catalog.products CASCADE;



-- GET ALL PRODUCTS
SELECT * FROM catalog.products;

-- CREATE PRODUCTS
INSERT INTO catalog.products (sku, name, description, quantity, cost, price, stock) VALUES
('SKU001', 'Producto A', 'Descripción del Producto A', 100, 50.00, 75.00),
('SKU002', 'Producto B', 'Descripción del Producto B', 200, 30.00, 45.00),
('SKU003', 'Producto C', 'Descripción del Producto C', 150, 20.00, 35.00);


-- ACTUALIZAR EL COSTO
UPDATE catalog.products SET cost = 60.00 WHERE sku = 'SKU001';

UPDATE catalog.products SET price = 80.00 WHERE sku = 'SKU001';

-- GET PRODUCT BY SKU
SELECT * FROM products.products WHERE sku = 'SKU001';

-- CAMBIAR NOMBRE DE UN ESQUEMA
ALTER SCHEMA products RENAME TO catalog;








--* OPCIÓN 1 TRANSACCIÓN PARA INSERTAR UN PRODUCTO JUNTO CON STOCK

BEGIN;

-- 1 INSERTAR EL PRODUCTO
INSERT INTO catalog.products (sku, name, description, quantity, cost, price, stock) VALUES
('SKU001', 'Producto A', 'Descripción del Producto A', 100, 50.00, 75.00);

-- 2. INSERTAR STOCK INICIAL
INSERT INTO inventory.stock (product_id, quantity) VALUES
(currval(pg_get_serial_sequence('catalog.products', 'id')), 0);

COMMIT; -- CONFIRMA AMBOS INSERTS


-- OPCION 2 CON RETURNING (MÁS ELEGANTE) (CTE (Common Table Expression) con INSERT)

-- ¿Qué es?
-- Es una expresión de tabla común que permite ejecutar múltiples operaciones en una sola consulta,
-- usando el resultado de una como entrada para la otra.

-- Propósito y por qué se usa:
-- - Atomicidad: Ambas operaciones son una sola transacción

-- - Evita ID hardcodeados: No necesitas saber el ID antes de insertar

-- - Más limpio que currval(): No dependes de secuencias directamente

-- - Mejor manejo de errores: Si falla el segundo INSERT, se revierte el primero

-- Cuándo se usa:
-- - Inserts relacionados en tablas diferentes
-- - Necesitas el ID autogenerado inmediatamente
-- -Operaciones complejas que requieren múltiples pasos
-- - Mantenimiento de integridad referencial

-- Ventaja sobre tu approach anterior:
-- - Más legible y explícito
-- - Menos propenso a errores de concurrencia
-- - No depende del estado de secuencias externas
-- Es una mejor práctica para operaciones de inserción relacionadas.
/*
WITH alias AS (
    consulta_que_devuelve_datos
)
consulta_principal_que_usa_el_alias
*/

WITH new_product AS (
    INSERT INTO catalog.products (sku, name, description, cost, price) 
    VALUES ('CAM-M-RD-24', 'Camiseta M Roja', 'Camiseta de algodón talla M', 8.50, 25.00)
    RETURNING id
)
INSERT INTO inventory.stock (product_id, quantity)
SELECT id, 0 FROM new_product;

-- OPCION 3: PARA MULTIPLES PRODUCTOS
-- BEGIN;
-- WITH new_products AS (
--     INSERT INTO catalog.products 
--     (sku, name, description, quantity, cost, price) VALUES
-- 	('SKU001', 'Producto A', 'Descripción del Producto A', 100, 50.00, 75.00),
-- 	('SKU002', 'Producto B', 'Descripción del Producto B', 200, 30.00, 45.00),
-- 	('SKU003', 'Producto C', 'Descripción del Producto C', 150, 20.00, 35.00);
-- )
-- INSERT INTO inventory.stock (product_id, quantity)
-- SELECT id, 0 FROM new_products;
-- COMMIT;



--* OPCION 4 MEJORADO PARA ESTABLECER STOCK INICIAL INDEPENDIENTE
BEGIN;

WITH product_data (sku, name, description, cost, price, initial_stock) AS (
    VALUES
    ('SKU002', 'Producto B', 'Descripción B', 30.00, 45.00, 20),
    ('SKU003', 'Producto C', 'Descripción C', 20.00, 35.00, 15)
),
new_products AS (
    INSERT INTO catalog.products (sku, name, description, cost, price)
    SELECT sku, name, description, cost, price FROM product_data
    RETURNING id, sku
)
INSERT INTO inventory.stock (product_id, quantity)
SELECT 
    new_products.id,
    product_data.initial_stock
FROM new_products
JOIN product_data ON new_products.sku = product_data.sku;

COMMIT;

-- --------------------------------------------------------
INSERT INTO catalog.products (sku, name, description, cost, price)
VALUES
('SKU001', 'Producto A', 'Descripción A', 50.00, 75.00);

INSERT INTO inventory.stock (product_id, quantity)
SELECT id, 10 FROM catalog.products;
-- --------------------------------------------------------

SELECT catalog.products.*, inventory.stock.quantity as stock FROM catalog.products
JOIN inventory.stock ON catalog.products.id = inventory.stock.product_id;

-- SELECTS

SELECT * from catalog.products;
SELECT * from inventory.stock;



-- CREATE TABLE inventory.movements (
--     id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
--     product_id UUID REFERENCES catalog.products(id),
--     movement_type VARCHAR(20) NOT NULL CHECK (movement_type IN (
--         'initial',      -- Stock inicial
--         'purchase',     -- Compra de proveedor
--         'sale',         -- Venta a cliente  
--         'return',       -- Devolución
--         'adjustment'    -- Ajuste manual
--     )),
--     quantity INT NOT NULL,  -- + para entradas, - para salidas
--     previous_stock INT NOT NULL,
--     new_stock INT NOT NULL,
--     reason TEXT,           -- Motivo del movimiento
--     created_by VARCHAR(100) DEFAULT 'system',
--     created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
-- );













-- BEGIN;

-- WITH product_data AS (
--     SELECT 'SKU001' as sku, 'Producto A' as name, 'Descripción A' as description, 50.00 as cost, 75.00 as price, 100 as initial_stock
--     UNION ALL
--     SELECT 'SKU002', 'Producto B', 'Descripción B', 30.00, 45.00, 200  -- ✅ SELECT
--     UNION ALL
--     SELECT 'SKU003', 'Producto C', 'Descripción C', 20.00, 35.00, 150  -- ✅ SELECT
-- ),
-- new_products AS (
--     INSERT INTO catalog.products (sku, name, description, cost, price)
--     SELECT sku, name, description, cost, price FROM product_data
--     RETURNING id, sku
-- )
-- INSERT INTO inventory.stock (product_id, quantity)
-- SELECT 
--     np.id,
--     pd.initial_stock
-- FROM new_products np
-- JOIN product_data pd ON np.sku = pd.sku;

-- COMMIT;



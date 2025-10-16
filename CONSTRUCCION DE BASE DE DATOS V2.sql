-----------------------------------------------------------
--* 1. CREACIÓN DE ESQUEMAS
-----------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS catalog;
CREATE SCHEMA IF NOT EXISTS inventory;
CREATE SCHEMA IF NOT EXISTS sales;




-----------------------------------------------------------
--* 2. TABLA PRODUCTOS (CATALOG)
-- Registra los productos disponibles en el inventario.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS catalog.products (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	sku VARCHAR(100) NOT NULL UNIQUE,
	name VARCHAR(255) NOT NULL UNIQUE,
	description TEXT,
	cost DECIMAL(10, 2) NOT NULL CHECK (cost >= 0),
	price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
	created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	-- GENERADA: Margen de Ganancia
	profit_margin DECIMAL(10, 2) GENERATED ALWAYS AS (price - cost) STORED,
	CONSTRAINT valid_pricing CHECK (price >= cost)
);



-----------------------------------------------------------
--* 3. TABLA STOCK (INVENTORY)
-- Mantiene el stock actual de cada producto.
-----------------------------------------------------------
CREATE TABLE inventory.stock (
    product_id UUID PRIMARY KEY REFERENCES catalog.products(id)
		ON DELETE CASCADE
		ON UPDATE CASCADE,
    -- Observación: La restricción CHECK (quantity >= 0) es importante. 
    -- Sin embargo, en bases de datos como PostgreSQL, si el stock real llegara a ser negativo por una venta rápida
    -- antes de un ajuste de entrada (algo conocido como overselling o sobreventa),
    -- esta restricción bloquearía el UPDATE que el trigger o el backend intentaría hacer.
    quantity INT NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);




-----------------------------------------------------------
--* 4. TABLA MOVIMIENTOS (INVENTORY)
-- Registra cada movimiento de inventario, ya sea entrada o salida, con detalles del cambio.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS inventory.movements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID REFERENCES catalog.products(id)
        ON DELETE CASCADE
		ON UPDATE CASCADE,
    
    -- El tipo/razón del movimiento (Justificación)
    movement_type VARCHAR(20) NOT NULL DEFAULT 'adjustment' CHECK (movement_type IN (
        'initial', 'purchase', 'sale', 'return', 'adjustment'
    )),
    
    -- Columna clave: usa el signo (Positivo/Negativo) para el movimiento
    quantity INT NOT NULL,
    
    -- COLUMNA GENERADA: Indica la dirección del stock.
    -- Evitamos el 'Ajuste 0' ya que 'movement_type' lo explica si quantity es 0.
    direction VARCHAR(10) GENERATED ALWAYS AS (
        CASE 
            WHEN quantity > 0 THEN 'ENTRY'  -- Entrada/Aumento de Stock
            WHEN quantity < 0 THEN 'EXIT'   -- Salida/Disminución de Stock
            ELSE 'NONE'                     -- No hay movimiento de stock (quantity = 0)
        END
    ) STORED,
    
    previous_stock INT NOT NULL,
    new_stock INT NOT NULL,
    notes TEXT,
    created_by VARCHAR(100) DEFAULT 'system',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);




-----------------------------------------------------------
--* 5. TABLA ORDENES DE COMPRA (SALES HEADER)
-- Registra la información general de la transacción.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.sales (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sale_date TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0),
    total_cost DECIMAL(10, 2) NOT NULL CHECK (total_cost >= 0), -- Para calcular la ganancia de toda la venta
    payment_method VARCHAR(50), -- Ej: 'cash', 'card', 'transfer'
    customer_name VARCHAR(255), -- Si manejas clientes
    user_id UUID, -- Quién realizó la venta (si tienes tabla de usuarios)
    CONSTRAINT valid_total_sale CHECK (total_amount >= total_cost)
);




-----------------------------------------------------------
--* 6. TABLA DETALLES DE ORDENES (SALES DETAILS)
-- Registra cada producto específico vendido dentro de una orden, capturando el precio exacto al momento de la venta.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.sale_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sale_id UUID NOT NULL REFERENCES sales.sales(id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    product_id UUID NOT NULL REFERENCES catalog.products(id)
        ON DELETE CASCADE, -- No deberías borrar un producto si ya tiene ventas debería ser RESTRICT
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL, -- Precio al que se vendió ese día
    unit_cost DECIMAL(10, 2) NOT NULL, -- Costo del producto ese día (importante para reportes)
    line_total DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    line_cost DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unit_cost) STORED,
    UNIQUE (sale_id, product_id)
);



-----------------------------------------------------------
--* INSERTAR UN PRODUCTO (TRANSACCIÓN)
-----------------------------------------------------------
BEGIN;

WITH new_product_params (sku, name, description, cost, price, movement_type, initial_quantity, notes, previous_stock) AS (
    VALUES (
        'DEF002',               --sku
        'Mug Logo',             --name
        'Una taza con logo',    -- description
        3.00,                   -- cost
        10.00,                  -- price
        'initial',              -- movement_type
        50,                     -- initial_quantity
        'Carga inicial de stock', -- notes
        0                       -- previous_stock (antes del movimiento inicial)
    )
),
inserted_product AS (
    -- (2) INSERT 1: Inserta y RETORNA TODOS los datos del producto
    INSERT INTO 
        catalog.products (sku, name, description, cost, price)
    SELECT 
        p.sku, 
        p.name, 
        p.description, 
        p.cost, 
        p.price 
    FROM 
        new_product_params p
    RETURNING 
        id, sku, name, description, cost, price, profit_margin -- Retornar las columnas GENERADAS es clave
),
inserted_stock AS (
    -- (3) INSERT 2: Inicializa Stock
    INSERT INTO 
        inventory.stock (product_id, quantity)
    SELECT 
        inserted_product.id,                    --product_id
        new_product_params.initial_quantity     -- quantity
    FROM 
        inserted_product 
        JOIN 
            new_product_params ON TRUE -- Unimos para obtener la cantidad
    RETURNING 
        product_id,
        quantity AS current_stock
),
inserted_movement AS (
    -- (4) INSERT 3: Registra Movimiento
    INSERT INTO 
        inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes)
    SELECT
        ip.id,                      -- product_id
        p.movement_type,            -- movement_type
        p.initial_quantity,         -- quantity (positiva para entrada)
        p.previous_stock,           -- previous_stock
        p.initial_quantity,         -- new_stock
        p.notes                     -- notes
    FROM 
        inserted_product ip 
        JOIN 
            new_product_params p ON TRUE
    RETURNING product_id, movement_type, quantity, previous_stock, new_stock, direction, created_at
)
-- (5) SENTENCIA PRINCIPAL (SELECT): Une todos los datos RETORNADOS para mostrar el resultado
SELECT
    p.sku, p.name, p.description, p.cost, p.price, p.profit_margin,
    inserted_stock.current_stock,
    inserted_movement.movement_type,
    inserted_movement.quantity AS movement_quantity,
    inserted_movement.previous_stock,
    inserted_movement.new_stock,
    inserted_movement.direction,
    inserted_movement.created_at AS movement_date
FROM
    inserted_product p
    JOIN 
        inserted_stock ON p.id = inserted_stock.product_id
    JOIN 
        inserted_movement ON p.id = inserted_movement.product_id;

COMMIT;

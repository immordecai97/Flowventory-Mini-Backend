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
        'initial', 'purchase', 'sale', 'return', 'adjustment', 'cancellation'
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
    status VARCHAR(20) NOT NULL DEFAULT 'completed'
    customer_name VARCHAR(255), -- Si manejas clientes
    user_id UUID, -- Quién realizó la venta (si tienes tabla de usuarios)
    CONSTRAINT valid_total_sale CHECK (total_amount >= total_cost)
    CONSTRAINT check_sale_status CHECK (status IN ('completed', 'cancelled', 'pending'));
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
    line_total DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED, -- line_total se refiere al total de la venta de ese producto específico (quantity * unit_price)
    line_cost DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unit_cost) STORED, -- line_cost se refiere al costo total de ese producto específico (quantity * unit_cost)
    UNIQUE (sale_id, product_id)
);



----------------------------------------------------------- todavia no
--* 7. TABLA REPORTES DIARIOS (DAILY CLOSURES)
-- Registra cierres diarios de ventas para reportes rápidos.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS reports.daily_closures (
    closing_date DATE PRIMARY KEY,
    number_of_sales INT NOT NULL,
    total_revenue DECIMAL(12, 2) NOT NULL,
    total_cost DECIMAL(12, 2) NOT NULL,
    total_profit DECIMAL(12, 2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);



-----------------------------------------------------------
--* INSERTAR UN PRODUCTO (TRANSACCIÓN)
-----------------------------------------------------------
BEGIN;

WITH new_product_params (sku, name, description, cost, price, movement_type, initial_quantity, notes, previous_stock) AS (
    VALUES (
        'DEF002',                   --sku
        'Mug Logo',                 --name
        'Una taza con logo',        -- description
        3.00,                       -- cost
        10.00,                      -- price
        'initial',                  -- movement_type
        50,                         -- initial_quantity
        'Carga inicial de stock',   -- notes
        0                           -- previous_stock (antes del movimiento inicial)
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







-----------------------------------------------------------
--* Registrar una Venta (Sale)
-----------------------------------------------------------
BEGIN;

-- (1) Define los productos y cantidades a vender (como un "carrito de compras")
WITH sale_items (sku, quantity_sold) AS (
    VALUES 
        ('DEF002', 2), -- Vender 2 unidades del 'Mug Logo'
        ('DEF003', 1)  -- Vender 1 unidad de otro producto (asegúrate que exista)
),
-- (2) Obtiene los datos completos de los productos a vender
products_to_sell AS (
    SELECT 
        p.id AS product_id,
        p.cost AS unit_cost,
        p.price AS unit_price,
        sale_items.quantity_sold
    FROM 
        catalog.products p
    JOIN 
        sale_items ON p.sku = sale_items.sku
),
-- (3) INSERT 1: Inserta el encabezado de la venta (sales.sales)
inserted_sale AS (
    INSERT INTO 
        sales.sales (total_amount, total_cost, payment_method)
    SELECT 
        SUM(pts.unit_price * pts.quantity_sold), -- total_amount (Calcula el total de la venta)
        SUM(pts.unit_cost * pts.quantity_sold),  -- total_cost (Calcula el costo total)
        'cash'                                   -- payment_method (Método de pago, ejemplo)
    FROM 
        products_to_sell pts
    RETURNING 
        id, total_amount, total_cost, sale_date
),
-- (4) INSERT 2: Inserta los detalles de la venta (sales.sale_details)
inserted_sale_details AS (
    INSERT INTO 
        sales.sale_details (sale_id, product_id, quantity, unit_price, unit_cost)
    SELECT 
        s.id,                   -- sale_id (del INSERT anterior)
        pts.product_id,         -- product_id
        pts.quantity_sold,      -- quantity
        pts.unit_price,         -- unit_price
        pts.unit_cost           -- unit_cost
    FROM 
        products_to_sell pts, 
        inserted_sale s -- El CROSS JOIN funciona porque inserted_sale tiene 1 fila
    RETURNING 
        id, sale_id, product_id, quantity, line_total
),
-- (5) UPDATE: Actualiza el stock de los productos vendidos
updated_stock AS (
    UPDATE 
        inventory.stock s
    SET 
        quantity = s.quantity - pts.quantity_sold
    FROM 
        products_to_sell pts
    WHERE 
        s.product_id = pts.product_id
    RETURNING 
        s.product_id,
        s.quantity + pts.quantity_sold AS previous_stock, -- Calcula el stock previo
        s.quantity AS new_stock                           -- El stock ya actualizado
),
-- (6) INSERT 3: Registra los movimientos de inventario de tipo 'sale'
inserted_movements AS (
    INSERT INTO 
        inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes)
    SELECT
        us.product_id,              -- product_id
        'sale',                     -- movement_type
        (pts.quantity_sold * -1),   -- quantity (La cantidad es NEGATIVA porque es una salida)
        us.previous_stock,          -- previous_stock
        us.new_stock,               -- new_stock
        'Venta ID: ' || (SELECT id FROM inserted_sale) -- notes (Nota con el ID de la venta)
    FROM 
        updated_stock us
        JOIN 
            products_to_sell pts ON us.product_id = pts.product_id
    RETURNING
        id, product_id, quantity, new_stock
)
-- (7) SELECT FINAL: Muestra un resumen de la venta realizada
SELECT 
    s.id AS sale_id,
    s.sale_date,
    s.total_amount,
    s.total_cost,
    p.sku,
    p.name,
    isd.quantity,
    isd.line_total
FROM 
    inserted_sale s
JOIN 
    inserted_sale_details isd ON s.id = isd.sale_id
JOIN 
    catalog.products p ON isd.product_id = p.id;

COMMIT;


--* preguntar por la venta desde fuera o sea basicamente es la factura de compra
SELECT
    -- --- DATOS DEL ENCABEZADO (Se repetirán en cada fila) ---
    s.id AS sale_id,
    s.sale_date,
    s.customer_name,
    s.payment_method,

    -- --- DATOS DE LAS LÍNEAS DE DETALLE (Únicos para cada fila) ---
    p.sku,
    p.name AS product_name,
    sd.quantity,
    sd.unit_price,
    sd.line_total,

    -- --- DATOS DE LOS TOTALES (Calculados y repetidos en cada fila) ---
    s.total_amount AS subtotal
--     (s.total_amount * 0.16) AS tax_amount, -- Calculamos el impuesto al vuelo
--     (s.total_amount * 1.16) AS final_total -- Calculamos el total final al vuelo

FROM
    sales.sales AS s
JOIN
    sales.sale_details AS sd ON s.id = sd.sale_id
JOIN
    catalog.products AS p ON sd.product_id = p.id
WHERE
    s.id = '7a417237-44df-4da0-8eb5-a9200436ba16'; -- ID de la venta que quieres imprimir

--* HISTORIAL DE VENTAS
SELECT
	sale.id AS sale_id,
	sale.sale_date,
	sale.payment_method,
	sale.status,
	
	product.sku,
    product.name AS product_name,
    saleDetail.quantity,
    saleDetail.unit_price,
    saleDetail.line_total,
    
    sale.total_amount AS subtotal
FROM
	sales.sales AS sale
	JOIN
		sales.sale_details AS saleDetail
			ON sale.id = saleDetail.sale_id
	JOIN 
		catalog.products AS product
			ON saleDetail.product_id = product.id
ORDER BY
	sale.sale_date DESC, sale.id;











-----------------------------------------------------------
--* Anular una Venta
-----------------------------------------------------------
BEGIN;

-- (1) Define el ID de la venta que quieres anular
WITH sale_to_cancel (id) AS (
    VALUES 
    ('put-sale-uuid-here'::UUID) -- Reemplaza con el UUID real de la venta a anular
),
-- (2) Actualiza el estado de la venta a 'cancelled'
updated_sale_status AS (
    UPDATE 
        sales.sales AS sale
    SET 
        status = 'cancelled'
    FROM 
        sale_to_cancel
    WHERE 
        sale.id = sale_to_cancel.id
    RETURNING 
        sale.id, sale.status
),
-- (3) Obtiene los productos y cantidades que se deben devolver al stock
items_to_return AS (
    SELECT 
        sd.product_id,
        sd.quantity
    FROM 
        sales.sale_details AS sd
        JOIN 
            sale_to_cancel AS stc ON sd.sale_id = stc.id
),
-- (4) UPDATE: Devuelve los productos al stock
updated_stock AS (
    UPDATE 
        inventory.stock s
    SET 
        quantity = s.quantity + itr.quantity -- Se SUMA la cantidad en lugar de restarla
    FROM 
        items_to_return itr
    WHERE 
        s.product_id = itr.product_id
    RETURNING
        s.product_id,
        s.quantity - itr.quantity AS previous_stock, -- El stock antes de la anulación
        s.quantity AS new_stock                -- El stock ya actualizado
),
-- (5) INSERT: Registra los movimientos de inventario de tipo 'cancellation'
inserted_movements AS (
    INSERT INTO 
        inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes)
    SELECT
        us.product_id,
        'cancellation',                          -- El tipo de movimiento es 'anulación'
        itr.quantity,                            -- La cantidad es POSITIVA porque es una entrada
        us.previous_stock,
        us.new_stock,
        'Anulación de Venta ID: ' || (SELECT id FROM sale_to_cancel)
    FROM 
        updated_stock us
    JOIN 
        items_to_return itr ON us.product_id = itr.product_id
    RETURNING
        id AS movement_id, product_id, new_stock
)
-- (6) SELECT FINAL: Muestra un resumen de la anulación
SELECT 
    'Venta Anulada' AS action,
    uss.id AS sale_id,
    uss.status,
    p.sku,
    p.name,
    im.new_stock
FROM 
    updated_sale_status uss
JOIN 
    inserted_movements im ON uss.id = (SELECT sale_id FROM sales.sale_details WHERE product_id = im.product_id AND sale_id = uss.id LIMIT 1)
JOIN 
    catalog.products p ON im.product_id = p.id;

COMMIT;







-----------------------------------------------------------
--* Proceso de Reportes Clave (Consultas)
-----------------------------------------------------------
-- A. Catálogo y Stock Actual (Punto 1 y 2)
-- Obtiene la lista de productos con su stock actual y margen de ganancia
SELECT
    p.sku,
    p.name,
    p.price,
    p.cost,
    p.profit_margin,
    COALESCE(s.quantity, 0) AS current_stock
FROM
    catalog.products p
LEFT JOIN
    inventory.stock s ON p.id = s.product_id
ORDER BY
    p.name;

-- B. Historial de Ventas (Punto 5)
-- Obtiene el historial de todas las ventas con detalle de ganancia
SELECT
    s.id AS sale_id,
    s.sale_date,
    p.name AS product_name,
    sd.quantity AS items_sold,
    sd.unit_price,
    sd.line_total AS revenue,
    (sd.line_total - sd.line_cost) AS profit
FROM
    sales.sales s
JOIN
    sales.sale_details sd ON s.id = sd.sale_id
JOIN
    catalog.products p ON sd.product_id = p.id
ORDER BY
    s.sale_date DESC;
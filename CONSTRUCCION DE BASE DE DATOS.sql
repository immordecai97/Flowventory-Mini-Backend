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
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);




-----------------------------------------------------------
--* 4. TABLA MOVIMIENTOS (INVENTORY)
-- Registra cada movimiento de inventario, ya sea entrada o salida, con detalles del cambio.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS inventory.movements (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	product_id UUID REFERENCES catalog.products(id),
	movement_type VARCHAR(20) NOT NULL CHECK (movement_type IN (
		'initial', 'purchase', 'sale', 'return', 'adjustment', 'layaway_out', 'layaway_return'
	)),
	quantity INT NOT NULL,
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
CREATE TABLE IF NOT EXISTS sales.orders (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	order_date TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
	customer_name VARCHAR(255),
	-- total_amount debe ser calculado y proporcionado por la lógica de la aplicación/función
	total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0), 
	discount_amount DECIMAL(10, 2) DEFAULT 0 CHECK (discount_amount >= 0),
	created_by VARCHAR(100) DEFAULT 'system',
	status VARCHAR(20) NOT NULL DEFAULT 'completed' CHECK (status IN ('completed', 'cancelled')),
	
	-- *** GENERADA: Monto Final (Total menos Descuento) ***
	final_amount DECIMAL(10, 2) GENERATED ALWAYS AS (total_amount - discount_amount) STORED,
	
	-- Restricción adicional para que el monto final no sea negativo
	CONSTRAINT check_discount_limit CHECK (discount_amount <= total_amount)
);




-----------------------------------------------------------
--* 6. TABLA DETALLES DE ORDENES (SALES DETAILS)
-- Registra cada producto específico vendido dentro de una orden, capturando el precio exacto al momento de la venta.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.order_details (
	id BIGSERIAL PRIMARY KEY, -- Usamos BIGSERIAL ya que esta tabla tendrá muchas filas
	order_id UUID REFERENCES sales.orders(id)
		ON DELETE CASCADE,
	product_id UUID REFERENCES catalog.products(id),
	quantity INT NOT NULL CHECK (quantity > 0),
	unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
	subtotal DECIMAL(10, 2) GENERATED ALWAYS AS (quantity * unit_price) STORED,

	-- Para asegurar unicidad por producto en la misma orden
	UNIQUE (order_id, product_id)
);




-----------------------------------------------------------
--* 7. TABLA ACUERDOS DE RESERVA/APARTADO (LAYAWAY AGREEMENTS)
-- Esta tabla rastrea la promesa de venta, el total a pagar y la fecha límite.
-- Registra los acuerdos de reserva, incluyendo detalles de pagos, estado y fechas importantes.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.layaway_agreements (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	customer_name VARCHAR(255) NOT NULL,
	start_date TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
	-- Fecha límite inicial: 30 días después de la fecha de inicio
	due_date TIMESTAMPTZ NOT NULL DEFAULT (CURRENT_TIMESTAMP + INTERVAL '30 days'),
	-- Este es el monto total de todos los productos reservados
	total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount >= 0),
	paid_amount DECIMAL(10, 2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
	-- Columna generada: Monto Pendiente por Pagar
	pending_amount DECIMAL(10, 2) GENERATED ALWAYS AS (total_amount - paid_amount) STORED,
	-- Seña mínima (ej. $5)
	initial_deposit DECIMAL(10, 2) NOT NULL CHECK (initial_deposit >= 0),
	-- Estado: 'active' (vigente), 'expired' (vencido), 'completed' (pagado y retirado), 'partial_return' (retorno parcial)
	status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'expired', 'completed', 'cancelled', 'partial_return')),
	notes TEXT,
	created_by VARCHAR(100) DEFAULT 'system',
	CONSTRAINT paid_not_over_total CHECK (paid_amount <= total_amount)
);




-----------------------------------------------------------
--* 8. TABLA DETALLES DE RESERVA/APARTADO (LAYAWAY DETAILS)
-- Registra qué productos y a qué precio se han reservado. IMPORTANTE:
-- Cuando un producto es apartado, debe ser separado del stock vendible (lo veremos en el flujo).
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.layaway_details (
	id BIGSERIAL PRIMARY KEY,
	agreement_id UUID REFERENCES sales.layaway_agreements(id) ON DELETE CASCADE,
	product_id UUID REFERENCES catalog.products(id),
	quantity_reserved INT NOT NULL CHECK (quantity_reserved > 0),
	unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
	-- Columna generada: Subtotal por esta línea
	subtotal DECIMAL(10, 2) GENERATED ALWAYS AS (quantity_reserved * unit_price) STORED,
	-- Cantidad que ya fue retirada (inicialmente 0)
	quantity_delivered INT NOT NULL DEFAULT 0 CHECK (quantity_delivered >= 0),
	-- Asegura unicidad por producto en el mismo apartado
	UNIQUE (agreement_id, product_id),
	-- Restricción: No se puede entregar más de lo reservado
	CONSTRAINT check_delivery_limit CHECK (quantity_delivered <= quantity_reserved)
);




-----------------------------------------------------------
--* 9. TABLA PAGOS DE RESERVA/APARTADO (LAYAWAY PAYMENTS)
-- Registra cada abono realizado por el cliente para el apartado.
-----------------------------------------------------------
CREATE TABLE IF NOT EXISTS sales.layaway_payments (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	agreement_id UUID REFERENCES sales.layaway_agreements(id) ON DELETE CASCADE,
	payment_date TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
	amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
	payment_method VARCHAR(50),
	notes TEXT,
	created_by VARCHAR(100) DEFAULT 'system'
);



-----------------------------------------------------------
--* FASE 1 INSERCIÓN DE DATOS INICIALES
-----------------------------------------------------------
--* 1. Insertar productos en el Catálogo
INSERT INTO catalog.products (sku, name, description, cost, price) VALUES
('TSHIRT-001', 'Camiseta Algodón Azul', 'Camiseta de manga corta 100% algodón, talla L', 10.00, 25.00),
('PANT-005', 'Jeans Slim Fit Negros', 'Pantalón vaquero ajustado, talla 32', 35.00, 75.00),
('SNEAKER-10', 'Zapatillas Deportivas Blancas', 'Zapatillas urbanas de cuero sintético, talla 40', 20.00, 50.00);

--* 2. Consulta de Productos para ver los IDs
SELECT id, sku, name FROM catalog.products;

--* 3.Registrar Stock Inicial (initial Movement)

-- Registrar movimiento inicial (Camiseta)
INSERT INTO inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes, created_by) VALUES
('ID_CAMISETA', 'initial', 50, 0, 50, 'Stock inicial por conteo de apertura', 'admin');

-- Registrar movimiento inicial (Pantalón)
INSERT INTO inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes, created_by) VALUES
('ID_PANTALON', 'initial', 20, 0, 20, 'Stock inicial por conteo de apertura', 'admin');

-- Registrar movimiento inicial (Zapatillas)
INSERT INTO inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes, created_by) VALUES
('ID_ZAPATILLA', 'initial', 30, 0, 30, 'Stock inicial por conteo de apertura', 'admin');


--* 4. Actualizar la tabla de Stock (Sincronizar)
-- Esto se hace con un INSERT O UPDATE (UPSERT)
INSERT INTO inventory.stock (product_id, quantity) VALUES
('ID_CAMISETA', 50),
('ID_PANTALON', 20),
('ID_ZAPATILLA', 30)
ON CONFLICT (product_id) DO UPDATE SET
	quantity = EXCLUDED.quantity,
	updated_at = CURRENT_TIMESTAMP;

-- Verificar Stock
SELECT p.name, s.quantity
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id;



-----------------------------------------------------------
--* FASE 2 Transaccional Básico - Compras (Entrada)
-----------------------------------------------------------

--* 1. Preparación: Obtener el ID del Producto
-- Si no lo tienes a mano, obtén el ID de la camiseta:
SELECT id, name, quantity
FROM catalog.products p
JOIN inventory.stock s ON p.id = s.product_id
WHERE p.sku = 'TSHIRT-001';
-- GUARDA ESTE ID: Reemplázalo donde diga 'ID_CAMISETA_REAL'

--* 2. Transacción Segura para Compra (Entrada)
-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. CTE: Leer y BLOQUEAR la fila de stock actual (evita condiciones de carrera)
WITH current_stock AS (
    SELECT
        product_id,
        quantity AS previous_stock -- Stock antes de la operación (50)
    FROM
        inventory.stock
    WHERE
        product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza con el ID real!
    FOR UPDATE -- BLOQUEA la fila para otros procesos
),

-- 2. CTE: Calcular e Insertar el Movimiento ('purchase')
movement_record AS (
    INSERT INTO inventory.movements (
        product_id, 
        movement_type, 
        quantity, 
        previous_stock, 
        new_stock, 
        notes, 
        created_by
    )
    SELECT
        cs.product_id,
        'purchase',
        10, -- Cantidad que ENTRA (positivo)
        cs.previous_stock,
        cs.previous_stock + 10, -- Nuevo stock calculado (50 + 10 = 60)
        'Compra de lote #45 del proveedor A',
        'caja-2'
    FROM
        current_stock cs
    RETURNING product_id, new_stock -- Devolvemos el nuevo stock calculado
),

-- 3. CTE: Actualizar la tabla de Stock (Fuente de Verdad)
update_stock AS (
    UPDATE inventory.stock ist
    SET
        quantity = mr.new_stock, -- Seteamos el nuevo stock (60)
        updated_at = CURRENT_TIMESTAMP
    FROM
        movement_record mr
    WHERE
        ist.product_id = mr.product_id
)

-- Selección final (opcional, solo para verificar en la consola el movimiento)
SELECT 'Compra Registrada' AS status, mr.new_stock AS stock_final
FROM movement_record mr;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;


--* 3. Verificación de Resultados

-- A. Verificar Stock Actual
SELECT p.name, s.quantity
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id
WHERE p.sku = 'TSHIRT-001';

-- RESULTADO ESPERADO: 60

-- B. Verificar Historial de Movimientos
SELECT movement_type, quantity, previous_stock, new_stock
FROM inventory.movements
WHERE product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza con el ID real!
ORDER BY created_at DESC;

-- RESULTADO ESPERADO:
-- movement_type | quantity | previous_stock | new_stock
-- --------------+----------+----------------+-----------
-- purchase      | 10       | 50             | 60
-- initial       | 50       | 0              | 50






-----------------------------------------------------------
--* FASE 3 Flujo Transaccional Estándar - Ventas (Salida)
-- Objetivo: Registrar la venta de 5 unidades de la "Camiseta Algodón Azul" (TSHIRT-001), 
-- que actualmente tiene 60 unidades en stock.
-- El stock final debe ser 55.
-----------------------------------------------------------

--* 1. Preparación: Obtener el ID del Producto
SELECT id, name, price, quantity
FROM catalog.products p
JOIN inventory.stock s ON p.id = s.product_id
WHERE p.sku = 'TSHIRT-001';
-- GUARDA ESTE ID y PRECIO:
-- ID_CAMISETA_REAL = [TU UUID]
-- PRECIO_VENTA_UNITARIO = 25.00


--* 2. Transacción Segura de Venta (Salida)
-- Esta transacción utiliza 6 pasos interconectados mediante CTEs (WITH) para asegurar:
-- 1- Bloqueo y Validación de Stock (no se vende si no hay suficiente).
-- 2- Registro de la Venta (sales.orders y sales.order_details).
-- 3- Registro de Movimiento de Inventario (inventory.movements).
-- 4- Actualización Final del Stock (inventory.stock).
-- Parámetros de la Venta:
-- - Cantidad Vendida: 5
-- - Precio Unitario: 25.00
-- - Monto Total (para sales.orders): 125.00 (5 * 25.00)
-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. Leer, Bloquear y Validar el Stock
-- Si la cantidad actual (60) es menor que la cantidad a vender (5), esta CTE no devuelve filas y las siguientes fallarán, abortando la venta.
WITH locked_stock AS (
    SELECT
        product_id,
        quantity AS previous_stock
    FROM
        inventory.stock
    WHERE
        product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza el ID!
        AND quantity >= 5 -- Condición crítica: ¿Hay suficiente stock?
    FOR UPDATE -- BLOQUEO para garantizar unicidad
),

-- 2. Insertar el Encabezado de la Orden (sales.orders)
order_header AS (
    INSERT INTO sales.orders (
        customer_name, 
        total_amount, 
        discount_amount, 
        created_by
    )
    -- Insertamos el monto total calculado por la aplicación
    VALUES ('Carlos Pérez', 125.00, 0.00, 'caja-1')
    RETURNING id AS order_id
),

-- 3. Insertar el Detalle de la Orden (sales.order_details)
order_detail AS (
    INSERT INTO sales.order_details (
        order_id, 
        product_id, 
        quantity, 
        unit_price
    )
    SELECT
        oh.order_id,
        ls.product_id,
        5, -- Cantidad vendida
        25.00 -- Precio de venta registrado al momento de la venta
    FROM
        order_header oh, locked_stock ls
    RETURNING order_id
),

-- 4. Registrar el Movimiento de Inventario ('sale')
movement_record AS (
    INSERT INTO inventory.movements (
        product_id, 
        movement_type, 
        quantity, 
        previous_stock, 
        new_stock, 
        notes, 
        created_by
    )
    SELECT
        ls.product_id,
        'sale',
        -5, -- Cantidad que SALE (negativo)
        ls.previous_stock,
        ls.previous_stock - 5, -- Nuevo stock (60 - 5 = 55)
        'Venta de orden ' || od.order_id,
        'caja-1'
    FROM
        locked_stock ls, order_detail od
    RETURNING product_id, new_stock
),

-- 5. Actualizar la tabla de Stock (Fuente de Verdad)
update_stock AS (
    UPDATE inventory.stock ist
    SET
        quantity = mr.new_stock,
        updated_at = CURRENT_TIMESTAMP
    FROM
        movement_record mr
    WHERE
        ist.product_id = mr.product_id
)

-- 6. Selección final para confirmar (muestra el ID de la orden y el nuevo stock)
SELECT 
    'Venta Registrada y Stock Actualizado' AS status, 
    oh.order_id,
    mr.new_stock AS stock_final
FROM 
    order_header oh, movement_record mr
LIMIT 1;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;

--* 3. Verificación de Resultados
-- Después de ejecutar la transacción, verifica los tres subsistemas:

-- A. Verificar Stock Actual
SELECT p.name, s.quantity
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id
WHERE p.sku = 'TSHIRT-001';

-- RESULTADO ESPERADO: 55

-- B. Verificar la Venta y Cálculos Generados
SELECT 
    o.customer_name, 
    o.total_amount, 
    o.final_amount, -- GENERADA: Debe ser 125.00
    od.quantity, 
    od.unit_price, 
    od.subtotal -- GENERADA: Debe ser 125.00
FROM sales.orders o
JOIN sales.order_details od ON o.id = od.order_id
WHERE od.product_id = 'ID_CAMISETA_REAL'
ORDER BY o.order_date DESC
LIMIT 1;

-- C. Verificar Historial de Movimientos
SELECT movement_type, quantity, previous_stock, new_stock
FROM inventory.movements
WHERE product_id = 'ID_CAMISETA_REAL'
ORDER BY created_at DESC;

-- RESULTADO ESPERADO: El último registro debe ser:
-- movement_type | quantity | previous_stock | new_stock
-- --------------+----------+----------------+-----------
-- sale          | -5       | 60             | 55








-----------------------------------------------------------
--* Fase 4: Gestión de Inventario Adicional
-- Objetivo: Utilizaremos el mismo patrón transaccional (BEGIN/COMMIT con FOR UPDATE) que ya dominas. 
-- Asumiremos que el stock actual de la Camiseta Algodón Azul (TSHIRT-001) es de 55 unidades.
-----------------------------------------------------------

--* 1. Flujo: Devolución de Cliente (return)
-- Una devolución es una entrada de inventario. El stock debe aumentar.

-- Objetivo: El cliente devuelve 3 unidades de la camiseta. El stock final debe ser 58.

-- Para este proceso, asumiremos que la devolución está vinculada a una orden de venta anterior 
-- (en un sistema real, se registraría un documento de "Crédito" o "Devolución", pero para el stock, es solo una entrada).
-- ID_CAMISETA_REAL = [TU UUID]
-- STOCK ACTUAL ESPERADO: 55

-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. CTE: Leer y BLOQUEAR el stock actual (55)
WITH current_stock AS (
    SELECT
        product_id,
        quantity AS previous_stock
    FROM
        inventory.stock
    WHERE
        product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza el ID!
    FOR UPDATE 
),

-- 2. CTE: Registrar el Movimiento ('return')
movement_record AS (
    INSERT INTO inventory.movements (
        product_id, 
        movement_type, 
        quantity, 
        previous_stock, 
        new_stock, 
        notes, 
        created_by
    )
    SELECT
        cs.product_id,
        'return',
        3, -- Cantidad que ENTRA (positivo)
        cs.previous_stock,
        cs.previous_stock + 3, -- Nuevo stock (55 + 3 = 58)
        'Devolución de cliente por talla incorrecta. Ref. Ord #XXX',
        'caja-2'
    FROM
        current_stock cs
    RETURNING product_id, new_stock
),

-- 3. CTE: Actualizar la tabla de Stock (Fuente de Verdad)
update_stock AS (
    UPDATE inventory.stock ist
    SET
        quantity = mr.new_stock,
        updated_at = CURRENT_TIMESTAMP
    FROM
        movement_record mr
    WHERE
        ist.product_id = mr.product_id
)

SELECT 'Devolución Registrada' AS status, mr.new_stock AS stock_final
FROM movement_record mr;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;


--* 2. Flujo: Ajuste de Inventario (adjustment)
-- Un ajuste se utiliza para corregir discrepancias después de un conteo físico (inventario). 
-- Puede ser una entrada (encontraste más) o una salida (encontraste menos).

-- Objetivo: Se realiza un conteo físico y se descubre que hay 5 unidades menos de las esperadas (error por pérdida o hurto). 
-- El stock final debe ser 53 (58 - 5).
-- ID_CAMISETA_REAL = [TU UUID]
-- STOCK ACTUAL ESPERADO: 58

-- ID_CAMISETA_REAL = [TU UUID]
-- STOCK ACTUAL ESPERADO: 58

-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. CTE: Leer y BLOQUEAR el stock actual (58)
WITH current_stock AS (
    SELECT
        product_id,
        quantity AS previous_stock
    FROM
        inventory.stock
    WHERE
        product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza el ID!
    FOR UPDATE 
),

-- 2. CTE: Registrar el Movimiento ('adjustment')
movement_record AS (
    INSERT INTO inventory.movements (
        product_id, 
        movement_type, 
        quantity, 
        previous_stock, 
        new_stock, 
        notes, 
        created_by
    )
    SELECT
        cs.product_id,
        'adjustment',
        -5, -- Cantidad que SALE por ajuste (NEGATIVO)
        cs.previous_stock,
        cs.previous_stock - 5, -- Nuevo stock (58 - 5 = 53)
        'Ajuste por diferencia detectada en inventario físico del 15/Oct',
        'admin'
    FROM
        current_stock cs
    RETURNING product_id, new_stock
),

-- 3. CTE: Actualizar la tabla de Stock (Fuente de Verdad)
update_stock AS (
    UPDATE inventory.stock ist
    SET
        quantity = mr.new_stock,
        updated_at = CURRENT_TIMESTAMP
    FROM
        movement_record mr
    WHERE
        ist.product_id = mr.product_id
)

SELECT 'Ajuste Registrado' AS status, mr.new_stock AS stock_final
FROM movement_record mr;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;





--* 3. Verificación Final de la Fase 4
-- Verifica que el stock actual sea 53 y que tengas los nuevos movimientos registrados.

-- A. Verificar Stock Actual
SELECT p.name, s.quantity
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id
WHERE p.sku = 'TSHIRT-001';

-- RESULTADO ESPERADO: 53

-- B. Verificar Historial de Movimientos Completo
SELECT movement_type, quantity, previous_stock, new_stock
FROM inventory.movements
WHERE product_id = 'ID_CAMISETA_REAL'
ORDER BY created_at DESC;

-- RESULTADO ESPERADO (los 4 últimos):
-- movement_type | quantity | previous_stock | new_stock
-- --------------+----------+----------------+-----------
-- adjustment    | -5       | 58             | 53  <-- Último
-- return        | 3        | 55             | 58
-- sale          | -5       | 60             | 55
-- purchase      | 10       | 50             | 60
-- ... (initial) ...


-----------------------------------------------------------
--* Fase 5: 1. Creación del Apartado (Reserva Inicial)
-- Esta transacción es la más larga, ya que debe realizar 4 acciones clave de forma atómica: 
-- Bloquear Stock, Registrar el Acuerdo, Detallar los Productos, Registrar la Seña y Mover el Stock.

-- Objetivo: El cliente "Ana López" reserva 10 camisetas.
-- 	- Stock Antes: 53.
-- 	- Movimiento: Stock Disponible baja 10. (Stock Real sigue siendo 53, pero 10 están reservados).
-- 	- Seña Inicial: $10.00.
-- 	- Total de la Reserva: 10 unidades×$25.00=$250.00.
-- 	- Stock Final Esperado: 43 (disponible para venta).
-----------------------------------------------------------

--* 1. Transacción de Reserva Inicial
-- ID_CAMISETA_REAL = [TU UUID]
-- PRECIO_UNITARIO = 25.00
-- STOCK ACTUAL ESPERADO: 53

-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. Leer, Bloquear y Validar el Stock para la reserva (10 unidades)
WITH locked_stock AS (
    SELECT
        product_id,
        quantity AS previous_stock
    FROM
        inventory.stock
    WHERE
        product_id = 'ID_CAMISETA_REAL' -- ¡Reemplaza el ID!
        AND quantity >= 10 -- ¿Hay suficiente stock para reservar?
    FOR UPDATE 
),

-- 2. Insertar el Encabezado del Acuerdo de Apartado (sales.layaway_agreements)
agreement_header AS (
    INSERT INTO sales.layaway_agreements (
        customer_name, 
        total_amount, 
        paid_amount, 
        initial_deposit,
        notes, 
        created_by
    )
    -- Total $250.00, Seña $10.00, Pagado $10.00
    SELECT
        'Ana López',
        250.00,
        10.00,
        10.00,
        'Apartado inicial de 10 camisetas por 30 días.',
        'caja-1'
    FROM locked_stock -- Solo inserta si hay stock
    RETURNING id AS agreement_id
),

-- 3. Insertar el Detalle de la Reserva (sales.layaway_details)
agreement_detail AS (
    INSERT INTO sales.layaway_details (
        agreement_id, 
        product_id, 
        quantity_reserved, 
        unit_price
    )
    SELECT
        ah.agreement_id,
        ls.product_id,
        10, -- Cantidad reservada
        25.00 -- Precio de la reserva
    FROM
        agreement_header ah, locked_stock ls
    RETURNING agreement_id
),

-- 4. Registrar el Pago de la Seña (sales.layaway_payments)
payment_record AS (
    INSERT INTO sales.layaway_payments (
        agreement_id, 
        amount, 
        payment_method, 
        notes, 
        created_by
    )
    SELECT
        ah.agreement_id,
        10.00, -- Monto de la seña
        'cash',
        'Seña inicial de apartado.',
        'caja-1'
    FROM
        agreement_header ah
),

-- 5. Registrar el Movimiento de Inventario ('layaway_out')
movement_record AS (
    INSERT INTO inventory.movements (
        product_id, 
        movement_type, 
        quantity, 
        previous_stock, 
        new_stock, 
        notes, 
        created_by
    )
    SELECT
        ls.product_id,
        'layaway_out',
        -10, -- Cantidad que SALE del stock vendible (negativo)
        ls.previous_stock, -- 53
        ls.previous_stock - 10, -- Nuevo stock (53 - 10 = 43)
        'Reserva para apartado ID: ' || ah.agreement_id,
        'caja-1'
    FROM
        locked_stock ls, agreement_header ah
    RETURNING product_id, new_stock
),

-- 6. Actualizar la tabla de Stock (Fuente de Verdad)
update_stock AS (
    UPDATE inventory.stock ist
    SET
        quantity = mr.new_stock,
        updated_at = CURRENT_TIMESTAMP
    FROM
        movement_record mr
    WHERE
        ist.product_id = mr.product_id
)

SELECT 
    'Apartado Inicial Registrado' AS status, 
    ah.agreement_id,
    mr.new_stock AS stock_disponible
FROM 
    agreement_header ah, movement_record mr
LIMIT 1;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;



-----------------------------------------------------------
--* Fase 5: 2. Abonos Intermedios (No afecta Inventario)
-- El cliente vuelve y abona una cantidad sin retirar la mercancía.

-- Objetivo: Registrar un abono de $50.00 para el acuerdo de Ana López.
-- 	- paid_amount debe subir de $10.00 a $60.00.
-- 	- pending_amount debe bajar de $240.00 a $190.00.
-----------------------------------------------------------

--* 1. Transacción de Abono
-- Necesitarás el ID del acuerdo que se generó en el paso anterior (columna agreement_id).
-- ID_APARTADO_REAL = [ID del acuerdo de Ana López]
-- Monto del abono: 50.00

-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. Registrar el Pago
INSERT INTO sales.layaway_payments (agreement_id, amount, payment_method, notes, created_by) VALUES
('ID_APARTADO_REAL', 50.00, 'card', 'Abono intermedio #1.', 'caja-1');

-- 2. Actualizar el Monto Pagado en el Acuerdo
UPDATE sales.layaway_agreements
SET paid_amount = paid_amount + 50.00,
    notes = notes || ' [Abono de $50.00]' -- Concatenamos la nota
WHERE id = 'ID_APARTADO_REAL';

SELECT 'Abono Registrado' AS status;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;

--* Verificación de Abono
SELECT 
    total_amount, 
    paid_amount, 
    pending_amount, -- Columna GENERADA
    status
FROM sales.layaway_agreements
WHERE id = 'ID_APARTADO_REAL';

-- RESULTADO ESPERADO:
-- total_amount | paid_amount | pending_amount | status
-- -------------+-------------+----------------+---------
-- 250.00       | 60.00       | 190.00         | active



-----------------------------------------------------------
--* Fase 5: 3. Retiro Completo (Finalización)
-- El cliente completa el pago y retira todos los productos.

-- Objetivo: Ana López paga los $190.00 restantes. El acuerdo pasa a completed.

-- Esto requiere: 1) Abono Final, 2) Actualización del Acuerdo, 3) Registro de la Venta Final (para fines de reportes de ventas diarias). 
-- El inventario no se toca, ya que se movió al inicio.
-----------------------------------------------------------

--* 1. Transacción de Retiro Completo
-- ID_APARTADO_REAL = [ID del acuerdo de Ana López]
-- ID_CAMISETA_REAL = [TU UUID]

-- *** INICIO DE LA TRANSACCIÓN ***
BEGIN;

-- 1. Registrar el Último Pago (190.00)
INSERT INTO sales.layaway_payments (agreement_id, amount, payment_method, notes, created_by) VALUES
('ID_APARTADO_REAL', 190.00, 'cash', 'Pago final de la reserva.', 'caja-1');

-- 2. Actualizar el Monto Pagado y el Estado del Acuerdo a 'completed'
UPDATE sales.layaway_agreements
SET 
    paid_amount = paid_amount + 190.00, -- Ahora será 250.00
    status = 'completed'
WHERE id = 'ID_APARTADO_REAL'
RETURNING id AS agreement_id;

-- 3. CTE: Insertar la Venta Final (Registro de Ventas Diarias)
-- La venta se crea usando los datos del acuerdo, capturando el ingreso final.
WITH final_sale_header AS (
    INSERT INTO sales.orders (customer_name, total_amount, discount_amount, created_by)
    VALUES ('Ana López (Layaway)', 250.00, 0.00, 'caja-1')
    RETURNING id AS order_id
)
-- 4. Insertar el Detalle de la Venta Final
INSERT INTO sales.order_details (order_id, product_id, quantity, unit_price)
SELECT
    fsh.order_id,
    ld.product_id,
    ld.quantity_reserved,
    ld.unit_price
FROM
    final_sale_header fsh, sales.layaway_details ld
WHERE
    ld.agreement_id = 'ID_APARTADO_REAL';


-- Actualizar la cantidad entregada en layaway_details
UPDATE sales.layaway_details
SET quantity_delivered = quantity_reserved
WHERE agreement_id = 'ID_APARTADO_REAL';

SELECT 'Apartado Finalizado y Venta Registrada' AS status;

-- *** CONFIRMAR LA TRANSACCIÓN ***
COMMIT;



-- Asumiendo que ejecutaste las tres transacciones de la Fase 5 (Reserva Inicial, Abono Intermedio y Retiro Completo), 
-- aquí tienes las queries de verificación clave. Reemplaza 'ID_CAMISETA_REAL' y 'ID_APARTADO_REAL' con los UUIDs que generaste.

--* Verificación de Inventario (inventory.stock y inventory.movements)
-- La Camiseta (TSHIRT-001) debe haber vuelto a su stock después de los movimientos de layaway_out (reserva) y la venta final.

--* Query 1.1: Verificar Stock Final Disponible
-- Verifica que el stock disponible es el que quedó después del proceso inicial de layaway_out (53 - 10 = 43).
-- El stock no se altera al finalizar el apartado, ya que la baja ocurrió en el paso 1 de la Fase 5.
SELECT 
    p.name, 
    s.quantity AS stock_disponible_final
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id
WHERE p.sku = 'TSHIRT-001';

-- RESULTADO ESPERADO: 43


--* Query 1.2: Verificar el Historial de Movimientos
-- Comprueba que haya un movimiento layaway_out por -10 (la reserva) y que la secuencia de stock (previous_stock y new_stock) sea correcta.
SELECT 
    created_at, 
    movement_type, 
    quantity, 
    previous_stock, 
    new_stock
FROM inventory.movements
WHERE product_id = 'ID_CAMISETA_REAL' 
ORDER BY created_at DESC
LIMIT 4;

-- EL MOVIMIENTO 'layaway_out' DEBE SER EL SEGUNDO O TERCERO DESDE ARRIBA:
-- movement_type | quantity | previous_stock | new_stock
-- --------------+----------+----------------+-----------
-- ...           | ...      | ...            | ...
-- layaway_out   | -10      | 53             | 43   <-- Baja de stock por reserva
-- ... (otros)   | ...      | ...            | ...


--* 2. Verificación del Sistema de Apartado (sales.layaway_agreements y sales.layaway_payments)
-- Comprueba que el acuerdo de Ana López se haya completado y que se hayan registrado los tres pagos.

--* Query 2.1: Verificar Estado del Acuerdo y Montos
-- El estado debe ser 'completed' y los montos deben sumar el total de la reserva ($250.00).
SELECT 
    customer_name, 
    status, 
    total_amount, 
    paid_amount, 
    pending_amount -- Columna GENERADA: debe ser 0.00
FROM sales.layaway_agreements
WHERE id = 'ID_APARTADO_REAL';

-- RESULTADO ESPERADO:
-- customer_name | status    | total_amount | paid_amount | pending_amount
-- ---------------+-----------+--------------+-------------+----------------
-- Ana López     | completed | 250.00       | 250.00      | 0.00

--* Query 2.2: Verificar Historial de Pagos
-- Debe haber exactamente 3 registros de pago sumando $250.00.
SELECT 
    SUM(amount) AS total_abonado, 
    COUNT(id) AS num_abonos
FROM sales.layaway_payments
WHERE agreement_id = 'ID_APARTADO_REAL';
-- RESULTADO ESPERADO:
-- total_abonado | num_abonos
-- --------------+------------
-- 250.00        | 3

--* este lo hice yo para ver la secuencia de pagos del apartado
WITH TotalAcuerdo AS (
    -- **PASO 1: Obtener el monto total del acuerdo (Reemplaza la tabla y columna según tu esquema)**
    SELECT total_amount AS monto_total
    FROM sales.layaway_agreements -- Suponemos esta tabla existe
    WHERE id = 'cfa32fcd-6f3d-40c5-987d-5551c38bf5d4'
)
SELECT 
    lp.amount AS abono_actual,
    lp.payment_method,
    lp.notes,
    
    -- **PASO 2: Calcular el Total Acumulado (Running Total)**
    SUM(lp.amount) OVER (
        ORDER BY lp.payment_date ASC -- Usa la columna cronológica: id, created_at, o payment_date
    ) AS total_acumulado,
    
    -- **PASO 3: Calcular el Restante**
    (SELECT monto_total FROM TotalAcuerdo) - SUM(lp.amount) OVER (
        ORDER BY lp.id ASC 
    ) AS restante_por_abonar
    
FROM sales.layaway_payments lp
WHERE agreement_id = 'cfa32fcd-6f3d-40c5-987d-5551c38bf5d4'
ORDER BY lp.payment_date ASC; -- Ordena las filas para ver la sucesión correctamente



--* 3. Verificación de la Venta Final (sales.orders)
-- Comprueba que la finalización del apartado generó un registro de venta estándar para fines de reportes diarios.

-- Query 3.1: Verificar la Orden de Venta Final
-- La orden debe reflejar la venta completa de las 10 camisetas.
SELECT 
    o.customer_name, 
    o.final_amount,
    od.quantity,
    od.unit_price,
    od.subtotal
FROM sales.orders o
JOIN sales.order_details od ON o.id = od.order_id
WHERE o.customer_name = 'Ana López (Layaway)'
ORDER BY o.order_date DESC
LIMIT 1;

-- RESULTADO ESPERADO:
-- customer_name         | final_amount | quantity | unit_price | subtotal
-- ----------------------+--------------+----------+------------+----------
-- Ana López (Layaway)   | 250.00       | 10       | 25.00      | 250.00











-----------------------------------------------------------
--* Fase 6: Flujo de Excepciones del Apartado
-- Esta fase se centra en manejar los escenarios que rompen el flujo normal de pago del apartado, 
-- especialmente la complejidad de la devolución parcial de productos por parte del cliente.

-- Para estas pruebas, crearemos un nuevo acuerdo de apartado con un ID distinto para evitar conflictos con el acuerdo completado de Ana López.
-----------------------------------------------------------

--* 1. Preparación: Crear un Nuevo Apartado de Prueba
-- Objetivo: Crear el acuerdo de prueba para el cliente "Pedro Mármol".
-- 	- Producto: Jeans Slim Fit Negros (PANT-005).
-- 	- Stock actual (de nuestro inicial): 20 unidades.
-- 	- Reserva: 5 unidades.
-- 	- Stock Disponible Final (para venta): 15.
-- 	- Precio Unitario (asumido): $75.00.
-- 	- Total de la Reserva: 5×$75.00=$375.00.
-- 	- Seña Inicial: $25.00.

-- Necesitas el ID real de los pantalones (PANT-005).

--*  Transacción: Reserva Inicial para Pedro
-- ID_PANTALON_REAL = [Tu UUID del PANT-005]



-- 1. BLOQUEAR STOCK: Verifica disponibilidad y bloquea la fila
--    para evitar que otro usuario compre el mismo producto.
WITH stock_check AS (
    SELECT
        product_id,
        quantity AS previous_stock -- Stock antes del cambio
    FROM
        inventory.stock
    WHERE
        product_id = '0e73e673-5c6c-4ee3-a297-058cdf7ee613' AND quantity >= 5
    FOR UPDATE
),

-- 2. INSERTAR ENCABEZADO Y CAPTURAR DATA CLAVE: Inserta el acuerdo
--    y usa RETURNING para capturar el nuevo ID y los datos de stock.
agreement_info AS (
    INSERT INTO
        sales.layaway_agreements (customer_name, total_amount, paid_amount, initial_deposit, notes, created_by)
    SELECT
        'Pedro Mármol',
        375.00,
        25.00,
        25.00,
        'Apartado inicial de 5 jeans.',
        'caja-1'
    FROM
        stock_check sc -- Se asegura que el INSERT solo corra si hay stock (1 fila)
    RETURNING
        id AS agreement_id,
        -- Traemos data del stock_check para el resto de las CTEs:
        (SELECT product_id FROM stock_check) AS product_id_val,
        (SELECT previous_stock FROM stock_check) AS previous_stock_val
),

-- 3. INSERTAR DETALLE DE LA RESERVA: Usa solo 'agreement_info' como fuente.
agreement_detail AS (
    INSERT INTO
        sales.layaway_details (agreement_id, product_id, quantity_reserved, unit_price)
    SELECT
        ah.agreement_id,        -- ID del nuevo acuerdo
        ah.product_id_val,      -- ID del producto reservado
        5,                      -- Cantidad reservada
        75.00
    FROM
        agreement_info ah
    RETURNING 1 -- Retornamos un dummy value ya que solo necesitamos que se ejecute
),

-- 4. REGISTRAR PAGO DE LA SEÑA: Usa solo 'agreement_info'.
payment_record AS (
    INSERT INTO
        sales.layaway_payments (agreement_id, amount, payment_method)
    SELECT
        ah.agreement_id,
        25.00,
        'cash'
    FROM
        agreement_info ah
),

-- 5. REGISTRAR MOVIMIENTO DE INVENTARIO: Usa solo 'agreement_info'.
movement_record AS (
    INSERT INTO
        inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes, created_by)
    SELECT
        ah.product_id_val,
        'layaway_out',
        -5, -- La cantidad reservada
        ah.previous_stock_val,
        ah.previous_stock_val - 5,
        'Reserva para apartado ID: ' || ah.agreement_id,
        'caja-1'
    FROM
        agreement_info ah
    RETURNING
        product_id,
        new_stock,
        (SELECT agreement_id FROM agreement_info) AS agreement_id_to_update
)

-- 6. ACTUALIZAR STOCK: Usa el resultado de 'movement_record' (Paso 5).
UPDATE
    inventory.stock ist
SET
    quantity = mr.new_stock
FROM
    movement_record mr
WHERE
    ist.product_id = mr.product_id
RETURNING
    mr.agreement_id_to_update AS new_layaway_id;

COMMIT;

-- GUARDA ESTE NUEVO ID DE APARTADO: Reemplázalo donde diga 'ID_APARTADO_PEDRO'


--* 2. Excepción 1: Extensión de la Fecha Límite
-- El cliente llama y pide una extensión por 15 días.

-- Objetivo: Simplemente actualizar la columna due_date.

-- ID_APARTADO_PEDRO = [ID del acuerdo de Pedro Mármol]
BEGIN;

UPDATE sales.layaway_agreements
SET 
    -- Agrega 15 días a la fecha actual de vencimiento
    due_date = due_date + INTERVAL '15 days',
    notes = notes || ' [Extensión de fecha límite de 15 días concedida el ' || CURRENT_DATE || ']'
WHERE id = 'ID_APARTADO_PEDRO';

SELECT 'Fecha de Apartado Extendida' AS status;

COMMIT;



--* 3. Excepción 2: Retiro Parcial por Abonos Pagados (El Caso Complejo) 
-- El cliente abonó $150.00 más. Su saldo es $175.00 (Seña $25.00 + Abono $150.00).
-- 	- Total a Pagar: $375.00.
-- 	- Pagado: $175.00.
-- 	- Unidades Reservadas: 5 (a $75.00 c/u).
-- 	- Equivalente a retirar: 175.00/75.00≈2.33 unidades.
-- 		- La tienda solo puede entregar 2 unidades enteras.
-- 	- Valor de la mercancía retirada: 2×$75.00=$150.00.
-- 	- Crédito remanente del cliente: $175.00−$150.00=$25.00.
-- Objetivo: Entregar 2 unidades y devolver las 3 unidades restantes al stock vendible.

-- Transacción: Abono y Retiro Parcial

-- ID_APARTADO_PEDRO = [ID del acuerdo de Pedro Mármol]
-- ID_PANTALON_REAL = [Tu UUID del PANT-005]
BEGIN;

-- ************************************
-- PASO A: REGISTRO DE ABONO Y CÁLCULOS
-- ************************************

-- 1. Registrar el Abono adicional de $150.00
INSERT INTO sales.layaway_payments (agreement_id, amount, payment_method, notes) VALUES
('ID_APARTADO_PEDRO', 150.00, 'transfer', 'Abono intermedio para retiro parcial.');

-- 2. Actualizar el acuerdo con el pago.
UPDATE sales.layaway_agreements
SET paid_amount = paid_amount + 150.00 -- 25.00 + 150.00 = 175.00
WHERE id = 'ID_APARTADO_PEDRO';


-- ************************************
-- PASO B: VENTA PARCIAL Y MOVIMIENTO DE INVENTARIO
-- ************************************

-- Variables para la transacción
-- Unidades a retirar (entregables): 2
-- Unidades a retornar a stock: 3 (5 - 2)
-- Valor retirado: 150.00 (2 * 75.00)
-- Crédito remanente de Pedro: 25.00 (175.00 - 150.00)

-- 3. CTE: Insertar la Venta (para las 2 unidades retiradas)
WITH partial_sale_header AS (
    INSERT INTO sales.orders (customer_name, total_amount, discount_amount, created_by, notes)
    VALUES (
        'Pedro Mármol (Retiro Parcial)', 
        150.00, 
        0.00, 
        'caja-1', 
        'Venta por retiro parcial de apartado. Saldo restante 25.00.'
    )
    RETURNING id AS order_id
),
partial_sale_detail AS (
    INSERT INTO sales.order_details (order_id, product_id, quantity, unit_price)
    SELECT
        psh.order_id,
        'ID_PANTALON_REAL', -- Reemplaza ID
        2, -- Se venden 2 unidades
        75.00
    FROM partial_sale_header psh
    RETURNING order_id
),

-- 4. CTE: Leer y Bloquear el stock para el retorno (Necesario para get previous_stock)
locked_stock AS (
    SELECT product_id, quantity AS previous_stock
    FROM inventory.stock
    WHERE product_id = 'ID_PANTALON_REAL' 
    FOR UPDATE
),

-- 5. CTE: Registrar Movimiento de Retorno ('layaway_return') para 3 unidades
movement_return AS (
    INSERT INTO inventory.movements (product_id, movement_type, quantity, previous_stock, new_stock, notes, created_by)
    SELECT 
        ls.product_id, 
        'layaway_return',
        3, -- Cantidad que REGRESA al stock vendible (POSITIVO)
        ls.previous_stock,
        ls.previous_stock + 3, -- Nuevo stock
        'Retorno de unidades no retiradas del apartado ID: ID_APARTADO_PEDRO',
        'caja-1'
    FROM locked_stock ls
    RETURNING new_stock
)

-- 6. Actualizar el Stock Disponible Final
UPDATE inventory.stock ist
SET quantity = mr.new_stock, updated_at = CURRENT_TIMESTAMP
FROM movement_return mr
WHERE ist.product_id = 'ID_PANTALON_REAL';

-- 7. Actualizar el Acuerdo de Apartado y Detalle (Cierre)
UPDATE sales.layaway_agreements
SET 
    status = 'partial_return',
    -- Se ajusta el total pagado al valor de la mercancía retirada (175.00 -> 150.00)
    paid_amount = 150.00, 
    notes = notes || ' [CERRADO: Retiro parcial de 2 unidades. Crédito restante de 25.00]'
WHERE id = 'ID_APARTADO_PEDRO';

-- Actualizar detalles para reflejar las 2 entregadas
UPDATE sales.layaway_details
SET quantity_delivered = 2
WHERE agreement_id = 'ID_APARTADO_PEDRO';

SELECT 'Apartado Cerrado por Retiro Parcial. 3 unidades devueltas a stock.' AS status;

COMMIT;



--* Verificación Final de la Fase 6

--* 1. Verificar Stock Final
-- - Stock Inicial (Pantalones): 20
-- - Fase 6.1 (Reserva): -5 (Stock = 15)
-- - Fase 6.3 (Retorno Parcial): +3 (Stock = 18)
SELECT p.name, s.quantity AS stock_disponible
FROM inventory.stock s
JOIN catalog.products p ON s.product_id = p.id
WHERE p.sku = 'PANT-005';
-- RESULTADO ESPERADO: 18

--* 2. Verificar el Acuerdo y los Montos Finales
SELECT 
    status, total_amount, paid_amount, pending_amount 
FROM sales.layaway_agreements
WHERE id = 'ID_APARTADO_PEDRO';

-- RESULTADO ESPERADO:
-- status         | total_amount | paid_amount | pending_amount
-- ----------------+--------------+-------------+----------------
-- partial_return | 375.00       | 150.00      | 225.00 
-- El 'paid_amount' final se ajusta al valor de la mercancía retirada ($150.00)

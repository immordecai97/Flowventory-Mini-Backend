--* TABLA PARA STOCK DE INVENTARIO
CREATE TABLE inventory.stock (
    product_id UUID PRIMARY KEY REFERENCES catalog.products(id)
		ON DELETE CASCADE
		ON UPDATE CASCADE,
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

--* FUNCIÓN PARA ACTUALIZAR STOCK Y REGISTRAR MOVIMIENTOS
CREATE OR REPLACE FUNCTION inventory.update_stock(
    p_product_id UUID,           -- ID del producto
    p_movement_type VARCHAR(20), -- Tipo: 'purchase', 'sale', etc.
    p_quantity INT,              -- Cantidad: +entra, -sale
    p_reason TEXT DEFAULT NULL,  -- Motivo opcional
    p_created_by VARCHAR(100) DEFAULT 'system' -- Quién lo hizo
) 
RETURNS UUID AS $$  -- Devuelve el ID del movimiento creado
DECLARE
    current_qty INT;  -- Variable para stock actual
    new_qty INT;      -- Variable para nuevo stock
    movement_id UUID; -- Variable para ID del movimiento
BEGIN
    -- 1. OBTENER STOCK ACTUAL del producto
    SELECT quantity INTO current_qty 
    FROM inventory.stock 
    WHERE product_id = p_product_id;
    
    -- Si no existe registro, empezar con 0
    IF current_qty IS NULL THEN
        current_qty := 0;
        INSERT INTO inventory.stock (product_id, quantity) 
        VALUES (p_product_id, 0);
    END IF;
    
    -- 2. CALCULAR NUEVO STOCK (actual + movimiento)
    new_qty := current_qty + p_quantity;
    
    -- 3. ACTUALIZAR TABLA STOCK
    UPDATE inventory.stock 
    SET quantity = new_qty, 
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = p_product_id;
    
    -- 4. REGISTRAR EN MOVIMENTS (historial)
    INSERT INTO inventory.movements (
        product_id, movement_type, quantity, 
        previous_stock, new_stock, reason, created_by
    ) VALUES (
        p_product_id, p_movement_type, p_quantity,
        current_qty, new_qty, p_reason, p_created_by
    ) RETURNING id INTO movement_id;
    
    -- 5. DEVOLVER ID del movimiento creado
    RETURN movement_id;
END;
$$ LANGUAGE plpgsql;





-- TABLA MOVIMIENTOS
CREATE TABLE IF NOT EXISTS inventory.movements (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	product_id UUID REFERENCES catalog.products(id),
	movement_type VARCHAR(20) NOT NULL CHECK (movement_type IN (
		'initial', 'purchase', 'sale', 'return', 'adjustment'
	)),
	quantity INT NOT NULL,
	previous_stock INT NOT NULL,
	new_stock INT NOT NULL,
	notes TEXT,
	created_by VARCHAR(100) DEFAULT 'system',
	created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);










/*
FASE 1: CATÁLOGO BÁSICO (¡YA HICISTE ESTO!)
- [x] Esquema `catalog`
- [x] Tabla `catalog.products` 

FASE 2: INVENTARIO BÁSICO (HACEMOS ESTO AHORA)
- [ ] Esquema `inventory`
- [ ] Tabla `inventory.stock` (stock actual)
- [ ] Tabla `inventory.movements` (historial)
- [ ] Función `inventory.update_stock()` (para manejar movimientos)

FASE 3: OPERACIONES BÁSICAS
- [ ] Esquema `operations` 
- [ ] Tabla `operations.purchases` (compras/entradas)
- [ ] Tabla `operations.sales` (ventas/salidas)
- [ ] Integrar con inventory

FASE 4: SISTEMA COMPLETO
- [ ] Esquema `sales` (apartados, reservas)
- [ ] Esquema `financial` (pagos, cuotas)
*/


--* SOLO AJUSTABA LAS "ACCIONES DE INTEGRIDAD REFERENCIAL" (REFERENTIAL INTEGRITY ACTIONS)
--* lo que llaman "las famosas cascadas"
-- BEGIN;
-- -- 1. Eliminar constraint vieja
-- ALTER TABLE inventory.stock 
-- DROP CONSTRAINT stock_product_id_fkey;

-- -- 2. Agregar constraint nueva con integridad referencial  
-- ALTER TABLE inventory.stock 
-- ADD CONSTRAINT stock_product_id_fkey 
-- FOREIGN KEY (product_id) REFERENCES catalog.products(id)
-- ON DELETE CASCADE
-- ON UPDATE CASCADE;
-- COMMIT;
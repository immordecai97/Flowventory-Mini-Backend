CREATE TABLE IF NOT EXISTS catalog.products (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	sku VARCHAR(100) NOT NULL UNIQUE,
	name VARCHAR(255) NOT NULL UNIQUE,
	description TEXT,
	quantity INT NOT NULL CHECK (quantity >= 0),
	cost DECIMAL(10, 2) NOT NULL CHECK (cost >= 0),
	price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
	-- stock INT NOT NULL CHECK (stock >= 0),
	created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
		--? Columna generada (computed column)
		--? Se calcula automáticamente en base a otras columnas
		--? STORED: Se almacena físicamente en la tabla
		--? VIRTUAL: Se calcula al vuelo (no se almacena)
	profit_margin DECIMAL(10, 2) GENERATED ALWAYS AS (price - cost) STORED,

--* ¿Por qué separarlo?
-- - Mensajes de error más claros
-- - Mejor mantenimiento
	CONSTRAINT valid_pricing CHECK (price >= cost)
);

INSERT INTO catalog.products (sku, name, description, quantity, cost, price, stock) VALUES
('SKU001', 'Producto A', 'Descripción del Producto A', 100, 50.00, 75.00),
('SKU002', 'Producto B', 'Descripción del Producto B', 200, 30.00, 45.00),
('SKU003', 'Producto C', 'Descripción del Producto C', 150, 20.00, 35.00);

-- todo list
-- probar si al actualizar costo o precio se actualiza profit_margin
UPDATE catalog.products SET cost = 60.00 WHERE sku = 'SKU001';
UPDATE catalog.products SET price = 80.00 WHERE sku = 'SKU002';
-- probar si al insertar un producto con price < cost falla
-- probar si al actualizar un producto con price < cost falla
-- probar si al insertar un producto con sku o name duplicado falla
-- probar si al insertar un producto con quantity, cost, price o stock negativo falla
-- probar si al actualizar un producto con quantity, cost, price o stock negativo falla
-- probar si al insertar un producto sin sku o name falla
-- probar si al actualizar un producto sin sku o name falla

--? SINTAXIS PARA ALTERAR TABLAS
-- Agregar columna
--* ALTER TABLE productos ADD COLUMN marca VARCHAR(100);

-- Modificar columna  
--* ALTER TABLE productos ALTER COLUMN precio TYPE DECIMAL(12,2);

-- Eliminar columna
--* ALTER TABLE productos DROP COLUMN marca;

--? SINTAXIS PARA ELIMINAR TABLAS
-- Eliminar simple
--* DROP TABLE productos;

-- Eliminar seguro
--* DROP TABLE IF EXISTS productos;

-- Eliminar en cascada (Elimina la tabla y todos los objetos que dependen de ella)
-- solo cuando la tabla es refereneciada por FK de otras tablas y quieres eliminar todo.
--* DROP TABLE productos CASCADE;

--* Recomendación: Evita CASCADE en producción, mejor borra manualmente.
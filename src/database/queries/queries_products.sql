-- GET ALL PRODUCTS
SELECT * FROM products.products;

-- GET PRODUCT BY ID
SELECT * FROM products.products WHERE id = $1;

-- GET PRODUCT BY SKU
SELECT * FROM products.products WHERE sku = $1;

-- GET PRODUCT BY NAME
SELECT * FROM products.products WHERE name ILIKE '%' || $1 || '%';

-- CREATE NEW PRODUCT
INSERT INTO products.products (sku, name, description, quantity, cost, price, stock)
VALUES ($1, $2, $3, $4, $5, $6, $7)
RETURNING *;

--? 1. ¿Por qué usan COALESCE?
--* Para actualizar solo si el nuevo valor NO es NULL.
--? 2. Diferencia:
--* SIN COALESCE (puede poner NULLs)
--* UPDATE usuarios SET nombre = NULL WHERE id = 1;
--* -- Resultado: nombre = NULL
--* -- CON COALESCE (evita NULLs)
--* UPDATE usuarios SET nombre = COALESCE('nuevo_nombre', nombre) WHERE id = 1;
--* Si 'nuevo_nombre' es NULL → mantiene el valor actual
--? 3. Propósito:
--* Mantener el valor actual cuando el nuevo valor es NULL.
--? 4. Parámetros de COALESCE:
--* COALESCE(valor1, valor2, ..., valorN)
--* Comportamiento:
--* Devuelve el PRIMER valor que NO sea NULL
--* Si todos son NULL → devuelve NULL
--* Ejemplo:
--* COALESCE(NULL, 'hola', 'mundo')        -- → 'hola'
--* COALESCE(NULL, NULL, 'último')         -- → 'último'  
--* COALESCE('primero', 'segundo')         -- → 'primero'
--* COALESCE(NULL, NULL, NULL)             -- → NULL
--? COALESCE = "El primer no nulo de la lista"

-- UPDATE PRODUCT BY ID
UPDATE products.products
SET sku = COALESCE($2, sku),
		name = COALESCE($3, name),
		description = COALESCE($4, description),
		quantity = COALESCE($5, quantity),
		cost = COALESCE($6, cost),
		price = COALESCE($7, price),
		stock = COALESCE($8, stock)
WHERE id = $1
RETURNING *;

-- DELETE PRODUCT BY ID
DELETE FROM products.products WHERE id = $1 RETURNING *;

-- DELETE ALL PRODUCTS
DELETE FROM products.products RETURNING *;

-- COUNT ALL PRODUCTS
SELECT COUNT(*) FROM products.products;

-- COUNT PRODUCTS WITH STOCK LESS THAN OR EQUAL TO A CERTAIN VALUE
SELECT COUNT(*) FROM products.products WHERE stock <= $1;

-- LIST PRODUCTS WITH STOCK LESS THAN OR EQUAL TO A CERTAIN VALUE
SELECT * FROM products.products WHERE stock <= $1;

-- LIST PRODUCTS WITH PRICE BETWEEN A CERTAIN RANGE
SELECT * FROM products.products WHERE price BETWEEN $1 AND $2;

-- LIST PRODUCTS WITH COST BETWEEN A CERTAIN RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2;

-- LIST PRODUCTS WITH QUANTITY BETWEEN A CERTAIN RANGE
SELECT * FROM products.products WHERE quantity BETWEEN $1 AND $2;

-- LIST PRODUCTS CREATED AFTER A CERTAIN DATE
SELECT * FROM products.products WHERE created_at >= $1;

-- LIST PRODUCTS UPDATED AFTER A CERTAIN DATE
SELECT * FROM products.products WHERE updated_at >= $1;

-- LIST PRODUCTS SORTED BY PRICE (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY price ASC; -- or DESC

-- LIST PRODUCTS SORTED BY COST (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY cost ASC; -- or DESC

-- LIST PRODUCTS SORTED BY QUANTITY (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY quantity ASC; -- or DESC

-- LIST PRODUCTS SORTED BY STOCK (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY stock ASC; -- or DESC

-- LIST PRODUCTS SORTED BY CREATED_AT (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY created_at ASC; -- or DESC

-- LIST PRODUCTS SORTED BY UPDATED_AT (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY updated_at ASC; -- or DESC

-- PAGINATE PRODUCTS (LIMIT AND OFFSET)
SELECT * FROM products.products LIMIT $1 OFFSET $2;

-- SEARCH PRODUCTS BY NAME OR DESCRIPTION
SELECT * FROM products.products WHERE name ILIKE '%' || $1 || '%' OR description ILIKE '%' || $1 || '%';

-- GET TOTAL VALUE OF INVENTORY (SUM OF COST * QUANTITY)
SELECT SUM(cost * quantity) AS total_inventory_value FROM products.products;

-- GET AVERAGE PRICE OF PRODUCTS
SELECT AVG(price) AS average_price FROM products.products;

-- GET MAXIMUM PRICE OF PRODUCTS
SELECT MAX(price) AS max_price FROM products.products;

-- GET MINIMUM PRICE OF PRODUCTS
SELECT MIN(price) AS min_price FROM products.products;

-- GET TOTAL NUMBER OF PRODUCTS WITH ZERO STOCK
SELECT COUNT(*) AS out_of_stock_count FROM products.products WHERE stock = 0;

-- GET TOTAL NUMBER OF PRODUCTS WITH LOW STOCK (LESS THAN A CERTAIN THRESHOLD)
SELECT COUNT(*) AS low_stock_count FROM products.products WHERE stock < $1;

-- RESTOCK PRODUCTS (INCREASE STOCK BY A CERTAIN AMOUNT)
UPDATE products.products SET stock = stock + $2 WHERE id = $1 RETURNING *;

-- DEDUCT STOCK FOR A SALE (DECREASE STOCK BY A CERTAIN AMOUNT)
UPDATE products.products SET stock = GREATEST(stock - $2, 0) WHERE id = $1 RETURNING *;

-- GET PRODUCTS WITH NEGATIVE STOCK (IF BUSINESS LOGIC ALLOWS IT)
SELECT * FROM products.products WHERE stock < 0;

-- ARCHIVE PRODUCTS (MOVE TO AN ARCHIVE TABLE, IF APPLICABLE)
-- INSERT INTO products.archived_products SELECT * FROM products.products WHERE id = $1 RETURNING *;

-- DELETE FROM products.products WHERE id = $1 RETURNING *;

-- RESTORE ARCHIVED PRODUCTS (IF APPLICABLE)
-- INSERT INTO products.products SELECT * FROM products.archived_products WHERE id = $1 RETURNING *;

-- DELETE FROM products.archived_products WHERE id = $1 RETURNING *;

-- BULK UPDATE PRICES BY A CERTAIN PERCENTAGE (E.G., INCREASE BY 10%)
UPDATE products.products SET price = price * (1 + $1 / 100) RETURNING *;

-- BULK UPDATE COSTS BY A CERTAIN PERCENTAGE (E.G., DECREASE BY 5%)
UPDATE products.products SET cost = cost * (1 - $1 / 100) RETURNING *;

-- GET PRODUCTS WITH PROFIT MARGIN ABOVE A CERTAIN THRESHOLD
SELECT * FROM products.products WHERE (price - cost) / price * 100 > $1;

-- GET PRODUCTS WITH PROFIT MARGIN BELOW A CERTAIN THRESHOLD
SELECT * FROM products.products WHERE (price - cost) / price * 100 < $1;

-- GET PRODUCTS ADDED IN THE LAST N DAYS
SELECT * FROM products.products WHERE created_at >= NOW() - INTERVAL '$1 days';

-- GET PRODUCTS UPDATED IN THE LAST N DAYS
SELECT * FROM products.products WHERE updated_at >= NOW() - INTERVAL '$1 days';

-- GET TOP N EXPENSIVE PRODUCTS
SELECT * FROM products.products ORDER BY price DESC LIMIT $1;

-- GET TOP N CHEAPEST PRODUCTS
SELECT * FROM products.products ORDER BY price ASC LIMIT $1;

-- GET TOP N PRODUCTS BY STOCK
SELECT * FROM products.products ORDER BY stock DESC LIMIT $1;

-- GET TOP N PRODUCTS BY QUANTITY
SELECT * FROM products.products ORDER BY quantity DESC LIMIT $1;

-- GET PRODUCTS WITH A SPECIFIC TAG (IF TAGS ARE IMPLEMENTED)
-- SELECT p.* FROM products.products p JOIN products.product_tags pt ON p.id = pt.product_id WHERE pt.tag = $1;

-- GET PRODUCTS WITH MULTIPLE TAGS (IF TAGS ARE IMPLEMENTED)
-- SELECT p.* FROM products.products p JOIN products.product_tags pt ON p.id = pt.product_id WHERE pt.tag = ANY($1::text[]);

-- GET PRODUCTS WITHIN A CERTAIN COST RANGE AND PRICE RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 AND price BETWEEN $3 AND $4;

-- GET PRODUCTS WITH A SPECIFIC SKU PATTERN
SELECT * FROM products.products WHERE sku ILIKE $1; -- e.g., 'SKU-%'

-- GET PRODUCTS WITH A SPECIFIC NAME PATTERN
SELECT * FROM products.products WHERE name ILIKE $1; -- e.g., '%Widget%'

-- GET PRODUCTS WITH A SPECIFIC DESCRIPTION PATTERN
SELECT * FROM products.products WHERE description ILIKE $1; -- e.g., '%high quality%'

-- GET PRODUCTS WITH ZERO QUANTITY
SELECT * FROM products.products WHERE quantity = 0;

-- GET PRODUCTS WITH QUANTITY BELOW A CERTAIN THRESHOLD
SELECT * FROM products.products WHERE quantity < $1;

-- GET PRODUCTS WITH QUANTITY ABOVE A CERTAIN THRESHOLD
SELECT * FROM products.products WHERE quantity > $1;

-- GET PRODUCTS WITHIN A CERTAIN QUANTITY RANGE
SELECT * FROM products.products WHERE quantity BETWEEN $1 AND $2;

-- GET PRODUCTS WITHIN A CERTAIN STOCK RANGE
SELECT * FROM products.products WHERE stock BETWEEN $1 AND $2;

-- GET PRODUCTS WITHIN A CERTAIN COST RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2;

-- GET PRODUCTS WITHIN A CERTAIN PRICE RANGE
SELECT * FROM products.products WHERE price BETWEEN $1 AND $2;

-- GET PRODUCTS SORTED BY NAME (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY name ASC; -- or DESC

-- GET PRODUCTS SORTED BY SKU (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY sku ASC; -- or DESC

-- GET PRODUCTS SORTED BY DESCRIPTION (ASCENDING OR DESCENDING)
SELECT * FROM products.products ORDER BY description ASC; -- or DESC

-- GET PRODUCTS WITH A SPECIFIC SUBSTRING IN NAME OR DESCRIPTION
SELECT * FROM products.products WHERE name ILIKE '%' || $1 || '%' OR description ILIKE '%' || $1 || '%';

-- GET PRODUCTS WITH A SPECIFIC SUBSTRING IN SKU
SELECT * FROM products.products WHERE sku ILIKE '%' || $1 || '%';

-- GET PRODUCTS WITH A SPECIFIC SUBSTRING IN NAME
SELECT * FROM products.products WHERE name ILIKE '%' || $1 || '%';

-- GET PRODUCTS WITH A SPECIFIC SUBSTRING IN DESCRIPTION
SELECT * FROM products.products WHERE description ILIKE '%' || $1 || '%';

-- GET PRODUCTS CREATED BETWEEN TWO DATES
SELECT * FROM products.products WHERE created_at BETWEEN $1 AND $2;

-- GET PRODUCTS UPDATED BETWEEN TWO DATES
SELECT * FROM products.products WHERE updated_at BETWEEN $1 AND $2;

-- GET PRODUCTS WITH A SPECIFIC COST AND PRICE
SELECT * FROM products.products WHERE cost = $1 AND price = $2;

-- GET PRODUCTS WITH A SPECIFIC COST OR PRICE
SELECT * FROM products.products WHERE cost = $1 OR price = $2;

-- GET PRODUCTS WITH A SPECIFIC COST
SELECT * FROM products.products WHERE cost = $1;

-- GET PRODUCTS WITH A SPECIFIC PRICE
SELECT * FROM products.products WHERE price = $1;

-- GET PRODUCTS WITH A SPECIFIC STOCK
SELECT * FROM products.products WHERE stock = $1;

-- GET PRODUCTS WITH A SPECIFIC QUANTITY
SELECT * FROM products.products WHERE quantity = $1;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, OR QUANTITY
SELECT * FROM products.products WHERE cost = $1 OR price = $2 OR stock = $3 OR quantity = $4;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, AND QUANTITY
SELECT * FROM products.products WHERE cost = $1 AND price = $2 AND stock = $3 AND quantity = $4;

-- GET PRODUCTS WITH A SPECIFIC COST RANGE, PRICE RANGE, STOCK RANGE, AND QUANTITY RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 AND price BETWEEN $3 AND $4 AND stock BETWEEN $5 AND $6 AND quantity BETWEEN $7 AND $8;

-- GET PRODUCTS WITH A SPECIFIC COST RANGE OR PRICE RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 OR price BETWEEN $3 AND $4;

-- GET PRODUCTS WITH A SPECIFIC STOCK RANGE OR QUANTITY RANGE
SELECT * FROM products.products WHERE stock BETWEEN $1 AND $2 OR quantity BETWEEN $3 AND $4;

-- GET PRODUCTS WITH A SPECIFIC COST RANGE AND PRICE RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 AND price BETWEEN $3 AND $4;

-- GET PRODUCTS WITH A SPECIFIC STOCK RANGE AND QUANTITY RANGE
SELECT * FROM products.products WHERE stock BETWEEN $1 AND $2 AND quantity BETWEEN $3 AND $4;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, OR QUANTITY RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 OR price BETWEEN $3 AND $4 OR stock BETWEEN $5 AND $6 OR quantity BETWEEN $7 AND $8;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, AND QUANTITY RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 AND price BETWEEN $3 AND $4 AND stock BETWEEN $5 AND $6 AND quantity BETWEEN $7 AND $8;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, OR QUANTITY
SELECT * FROM products.products WHERE cost = $1 OR price = $2 OR stock = $3 OR quantity = $4;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, AND QUANTITY
SELECT * FROM products.products WHERE cost = $1 AND price = $2 AND stock = $3 AND quantity = $4;

-- GET PRODUCTS WITH A SPECIFIC COST, PRICE, STOCK, OR QUANTITY RANGE
SELECT * FROM products.products WHERE cost BETWEEN $1 AND $2 OR price BETWEEN $3 AND $4 OR stock BETWEEN $5 AND $6 OR quantity BETWEEN $7 AND $8;


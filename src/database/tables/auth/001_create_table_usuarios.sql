CREATE TABLE IF NOT EXISTS auth.users (
	id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	email VARCHAR(255) NOT NULL UNIQUE,
	password VARCHAR(255) NOT NULL,
	created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
	updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);


-- VER VALIDACIONES LUEGO
-- -- Teléfono (solo números)
-- CHECK (telefono ~ '^[0-9]{10}$')

-- -- Email básico
-- CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')

-- -- Tarjeta (16 dígitos)
-- CHECK (tarjeta ~ '^[0-9]{16}$')
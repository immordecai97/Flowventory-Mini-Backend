# NOMENCLATURA PARA ARCHIVOS SQL

## ESQUEMAS (schemas/)
## Convención:
	- Numero Indice + Prefijo schema + nombre descriptivo
	- Ej: 001_schema_core.sql
`
schemas/
├── 001_schema_core.sql
├── 002_schema_seguridad.sql
├── 003_schema_auditoria.sql
└── 004_schema_reportes.sql
`

## TABLAS (tables/)
### Convención:
	- Snake_case: En plural.
	- Ej: users, products_categories
`
tables/
├── core/
│   ├── 001_create_table_usuarios.sql
│   ├── 002_create_table_clientes.sql
│   └── 003_create_table_productos.sql
├── seguridad/
│   ├── 001_create_table_roles.sql
│   └── 002_create_table_permisos.sql
└── auditoria/
    └── 001_create_table_logs.sql
`

## TABLAS (tables/)
### Convención: 
	- Prefijo vw_ + nombre descriptivo
	- Ej: vw_users_actives
`
tables/
├── core/
│   ├── 001_create_table_usuarios.sql
│   ├── 002_create_table_clientes.sql
│   └── 003_create_table_productos.sql
├── seguridad/
│   ├── 001_create_table_roles.sql
│   └── 002_create_table_permisos.sql
└── auditoria/
    └── 001_create_table_logs.sql
`

## VISTAS (views/)
### Convención:
	- Numero indice + Prefijo vw_ + nombre descriptivo
	- vw_usuarios_activos, vw_ventas_mensuales
`
views/
├── 001_view_usuarios_activos.sql
├── 002_view_ventas_diarias.sql
├── 003_view_inventario_actual.sql
└── 004_view_reportes_consolidados.sql
`

## ALTERACIONES (migrations/)
`
migrations/
├── 001_alter_table_usuarios_add_email.sql
├── 002_alter_table_productos_add_categoria.sql
├── 003_create_index_usuarios_email.sql
└── 004_add_foreign_key_ventas_clientes.sql
`

## FUNCIONES (functions/)
### Convención: 
	- Prefijo fn_ + verbo descriptivo
	- fn_calcular_total, fn_obtener_estadisticas
`
functions/
├── 001_function_calcular_edad.sql
└── 002_function_obtener_estadisticas.sql

## PROCEDIMIENTOS ( procedures/)
### Convención:
	- Prefijo sp_ + verbo descriptivo
	- sp_actualizar_inventario, sp_generar_reporte
procedures/
├── 001_procedure_actualizar_inventario.sql
└── 002_procedure_generar_reporte.sql
`

## DATOS INICIALES (seeds/)
`
seeds/
├── 001_seed_roles.sql
├── 002_seed_usuarios_admin.sql
└── 003_seed_configuracion.sql
`
# Gym Management Database · MySQL

Base de datos relacional para un gimnasio ficticio, **Hércules 2030**: membresías, clases, nutrición, ventas, parqueo, casilleros y equipos. Incluye el modelo, los datos de prueba y las consultas que responden preguntas de negocio.

**Tecnologías:** MySQL 8 · SQL (DDL, DML, vistas, índices, triggers, procedimientos almacenados)

## Qué incluye
- **13 tablas**, 14 llaves foráneas, 39 reglas `CHECK` y 35 351 registros.
- **Consultas de negocio:** JOIN, agrupación, subconsultas y análisis estratégico.
- **3 vistas** para clientes activos, ingresos mensuales y ocupación de clases.
- **2 triggers:** bitácora de ventas y control de sobrecupo en clases.
- **2 procedimientos:** venta transaccional con control de inventario y reporte de ingresos.

## Resultados destacados
- Productos y membresías generan el **89,9 %** de los ingresos.
- Con índices, el reporte de ingresos pasó de revisar **12 000 filas a 1 770**, y el conteo de cupos, de **5 000 a 10**.
- Se detectaron problemas de calidad de datos, como 729 membresías "activas" que ya habían vencido.

## Cómo ejecutarlo
> `01_esquema.sql` elimina y vuelve a crear la base `gimnasio_hercules_2030`.

Ejecuta los scripts de `sql/` en orden numérico, en MySQL Workbench o desde la terminal (Bash):

```bash
for f in sql/*.sql; do cat "$f"; done | mysql --default-character-set=utf8mb4 -u root -p
```

Los datos son ficticios. Proyecto desarrollado en equipo.

-- Gimnasio Hércules 2030
-- Director General - documentación, datos e integridad

USE gimnasio_hercules_2030;

-- ---------------------------------------------------------------------
-- 1. Documentación de las tablas (comentarios almacenados en el DDL)
-- ---------------------------------------------------------------------
SELECT TABLE_NAME AS tabla, TABLE_COMMENT AS descripcion
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'gimnasio_hercules_2030' AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Diccionario consultable: tabla, columna, tipo, nulos y llaves
SELECT TABLE_NAME AS tabla, COLUMN_NAME AS columna, COLUMN_TYPE AS tipo,
       IS_NULLABLE AS acepta_null, COLUMN_KEY AS llave, COLUMN_DEFAULT AS valor_defecto
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'gimnasio_hercules_2030'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- ---------------------------------------------------------------------
-- 2. Datos definitivos cargados (registros por tabla)
-- ---------------------------------------------------------------------
SELECT 'clientes' AS tabla, COUNT(*) AS registros FROM clientes
UNION ALL SELECT 'empleados',     COUNT(*) FROM empleados
UNION ALL SELECT 'membresias',    COUNT(*) FROM membresias
UNION ALL SELECT 'nutricion',     COUNT(*) FROM nutricion
UNION ALL SELECT 'clases',        COUNT(*) FROM clases
UNION ALL SELECT 'inscripciones', COUNT(*) FROM inscripciones
UNION ALL SELECT 'productos',     COUNT(*) FROM productos
UNION ALL SELECT 'ventas',        COUNT(*) FROM ventas
UNION ALL SELECT 'casilleros',    COUNT(*) FROM casilleros
UNION ALL SELECT 'parqueos',      COUNT(*) FROM parqueos
UNION ALL SELECT 'equipos',       COUNT(*) FROM equipos
UNION ALL SELECT 'uso_equipos',   COUNT(*) FROM uso_equipos;

-- ---------------------------------------------------------------------
-- 3. Integridad referencial
-- ---------------------------------------------------------------------
SELECT TABLE_NAME AS tabla_hija, COLUMN_NAME AS columna,
       REFERENCED_TABLE_NAME AS tabla_padre, REFERENCED_COLUMN_NAME AS columna_padre
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'gimnasio_hercules_2030' AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;

-- 3.2 Registros huérfanos por relación (resultado esperado: 0 en todas)
SELECT 'membresias -> clientes' AS relacion, COUNT(*) AS huerfanos
FROM membresias h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'nutricion -> clientes', COUNT(*)
FROM nutricion h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'nutricion -> empleados', COUNT(*)
FROM nutricion h LEFT JOIN empleados p ON p.id_empleado = h.id_empleado WHERE p.id_empleado IS NULL
UNION ALL SELECT 'clases -> empleados', COUNT(*)
FROM clases h LEFT JOIN empleados p ON p.id_empleado = h.id_empleado WHERE p.id_empleado IS NULL
UNION ALL SELECT 'inscripciones -> clientes', COUNT(*)
FROM inscripciones h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'inscripciones -> clases', COUNT(*)
FROM inscripciones h LEFT JOIN clases p ON p.id_clase = h.id_clase WHERE p.id_clase IS NULL
UNION ALL SELECT 'ventas -> clientes', COUNT(*)
FROM ventas h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'ventas -> productos', COUNT(*)
FROM ventas h LEFT JOIN productos p ON p.id_producto = h.id_producto WHERE p.id_producto IS NULL
UNION ALL SELECT 'casilleros -> clientes', COUNT(*)
FROM casilleros h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente
WHERE h.id_cliente IS NOT NULL AND p.id_cliente IS NULL
UNION ALL SELECT 'parqueos -> clientes', COUNT(*)
FROM parqueos h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'equipos -> empleados', COUNT(*)
FROM equipos h LEFT JOIN empleados p ON p.id_empleado = h.id_empleado WHERE p.id_empleado IS NULL
UNION ALL SELECT 'uso_equipos -> clientes', COUNT(*)
FROM uso_equipos h LEFT JOIN clientes p ON p.id_cliente = h.id_cliente WHERE p.id_cliente IS NULL
UNION ALL SELECT 'uso_equipos -> equipos', COUNT(*)
FROM uso_equipos h LEFT JOIN equipos p ON p.id_equipo = h.id_equipo WHERE p.id_equipo IS NULL;

-- 3.3 Reglas de negocio que cumplen los datos (resultado esperado: 0)
SELECT 'Venta con total distinto de cantidad x precio' AS regla, COUNT(*) AS casos
FROM ventas v JOIN productos p ON p.id_producto = v.id_producto
WHERE v.total <> v.cantidad * p.precio
UNION ALL
SELECT 'Sesión de clase con más reservas que su capacidad', COUNT(*)
FROM (SELECT i.id_clase, i.fecha_inscripcion, COUNT(*) AS reservas, MAX(c.capacidad) AS capacidad
      FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase
      WHERE i.estado <> 'Cancelada'
      GROUP BY i.id_clase, i.fecha_inscripcion) s
WHERE s.reservas > s.capacidad
UNION ALL
SELECT 'Cita atendida por un empleado que no es nutricionista', COUNT(*)
FROM nutricion n JOIN empleados e ON e.id_empleado = n.id_empleado WHERE e.rol <> 'Nutricionista'
UNION ALL
SELECT 'Clase impartida por un empleado que no es instructor', COUNT(*)
FROM clases c JOIN empleados e ON e.id_empleado = c.id_empleado WHERE e.rol <> 'Instructor';

-- ---------------------------------------------------------------------
-- 4. Calidad de los datos recibidos (hallazgos para la gerencia)
-- ---------------------------------------------------------------------
SELECT 'Membresías "Activa" ya vencidas a la fecha de corte' AS hallazgo, COUNT(*) AS casos
FROM membresias WHERE estado = 'Activa' AND fecha_vencimiento < '2026-06-04'
UNION ALL
SELECT 'Membresías que inician antes del registro del cliente', COUNT(*)
FROM membresias m JOIN clientes c ON c.id_cliente = m.id_cliente
WHERE m.fecha_inicio < c.fecha_registro
UNION ALL
SELECT 'Compras (cliente y fecha) anteriores al registro del cliente', COUNT(*)
FROM (SELECT DISTINCT v.id_cliente, v.fecha_venta FROM ventas v
      JOIN clientes c ON c.id_cliente = v.id_cliente
      WHERE v.fecha_venta < c.fecha_registro) x
UNION ALL
SELECT 'Citas "Programada" con fecha pasada', COUNT(*)
FROM nutricion WHERE estado_cita = 'Programada' AND fecha_cita < '2026-06-04'
UNION ALL
SELECT 'Inscripciones "Reservada" con fecha pasada', COUNT(*)
FROM inscripciones WHERE estado = 'Reservada' AND fecha_inscripcion < '2026-06-04'
UNION ALL
SELECT 'Reservas de natación con un plan sin natación (Básica o Plus)', COUNT(*)
FROM inscripciones i
JOIN clases c ON c.id_clase = i.id_clase
JOIN membresias m ON m.id_cliente = i.id_cliente
WHERE c.tipo_clase LIKE 'Natación%' AND m.nombre_membresia IN ('Básica', 'Plus')
  AND i.estado <> 'Cancelada'
UNION ALL
SELECT 'Clientes inactivos o suspendidos con membresía "Activa"', COUNT(*)
FROM clientes c JOIN membresias m ON m.id_cliente = c.id_cliente
WHERE c.estado <> 'Activo' AND m.estado = 'Activa'
UNION ALL
SELECT 'Usos registrados de equipos en mantenimiento', COUNT(*)
FROM uso_equipos u JOIN equipos e ON e.id_equipo = u.id_equipo
WHERE e.estado = 'En mantenimiento';

-- Casilleros: se conservó la asignación activa más reciente de cada uno (relación 1:1)
SELECT estado, COUNT(*) AS casilleros FROM casilleros GROUP BY estado;

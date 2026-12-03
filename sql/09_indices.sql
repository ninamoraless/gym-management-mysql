-- Gimnasio Hércules 2030
-- Administrador de Base de Datos - 2 índices y su medición

USE gimnasio_hercules_2030;

-- Índice 1: reportes de ingresos por período.
CREATE INDEX idx_ventas_estado_fecha_total
    ON ventas (estado, fecha_venta, total);

-- Índice 2: control de cupos por sesión.
CREATE INDEX idx_inscripciones_clase_fecha_estado
    ON inscripciones (id_clase, fecha_inscripcion, estado);

-- Medición: sin índice (IGNORE INDEX) y con índice
ANALYZE TABLE ventas, inscripciones;

-- ---------------------------------------------------------------------
-- Índice 1: idx_ventas_estado_fecha_total
-- ---------------------------------------------------------------------
SELECT '=== SIN ÍNDICE: ingresos por ventas pagadas en un trimestre ===' AS etapa;
EXPLAIN
SELECT SUM(total) FROM ventas IGNORE INDEX (idx_ventas_estado_fecha_total, idx_ventas_fecha)
WHERE estado = 'Pagada' AND fecha_venta BETWEEN '2026-01-01' AND '2026-03-31';

SELECT '=== CON ÍNDICE: ingresos por ventas pagadas en un trimestre ===' AS etapa;
EXPLAIN
SELECT SUM(total) FROM ventas
WHERE estado = 'Pagada' AND fecha_venta BETWEEN '2026-01-01' AND '2026-03-31';

-- ---------------------------------------------------------------------
-- Índice 2: idx_inscripciones_clase_fecha_estado
-- ---------------------------------------------------------------------
SELECT '=== SIN ÍNDICE: reservas de una sesión (lo que cuenta el trigger) ===' AS etapa;
EXPLAIN
SELECT COUNT(*) FROM inscripciones IGNORE INDEX (idx_inscripciones_clase_fecha_estado)
WHERE id_clase = 18 AND fecha_inscripcion = '2025-03-20' AND estado <> 'Cancelada';

SELECT '=== CON ÍNDICE: reservas de una sesión (lo que cuenta el trigger) ===' AS etapa;
EXPLAIN
SELECT COUNT(*) FROM inscripciones
WHERE id_clase = 18 AND fecha_inscripcion = '2025-03-20' AND estado <> 'Cancelada';

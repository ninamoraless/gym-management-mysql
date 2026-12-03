-- Gimnasio Hércules 2030
-- Coordinador de Inteligencia de Negocios - 3 vistas

USE gimnasio_hercules_2030;

-- Vista 1: Clientes activos.
CREATE OR REPLACE VIEW v_clientes_activos AS
SELECT c.id_cliente,
       CONCAT(c.nombre, ' ', c.apellido) AS cliente,
       c.correo, c.telefono,
       m.nombre_membresia, m.precio AS precio_mensual,
       m.fecha_inicio, m.fecha_vencimiento,
       DATEDIFF(m.fecha_vencimiento, '2026-06-04') AS dias_para_vencer
FROM clientes c
JOIN membresias m ON m.id_cliente = c.id_cliente
WHERE c.estado = 'Activo'
  AND m.estado = 'Activa'
  AND m.fecha_vencimiento >= '2026-06-04';

-- Vista 2: Ingresos mensuales por línea de negocio (solo ingresos efectivos).
CREATE OR REPLACE VIEW v_ingresos_mensuales AS
SELECT mes,
       SUM(CASE WHEN linea = 'Membresías' THEN monto ELSE 0 END) AS membresias,
       SUM(CASE WHEN linea = 'Productos'  THEN monto ELSE 0 END) AS productos,
       SUM(CASE WHEN linea = 'Nutrición'  THEN monto ELSE 0 END) AS nutricion,
       SUM(CASE WHEN linea = 'Clases'     THEN monto ELSE 0 END) AS clases,
       SUM(CASE WHEN linea = 'Parqueo'    THEN monto ELSE 0 END) AS parqueo,
       SUM(monto) AS total
FROM (SELECT DATE_FORMAT(fecha_inicio, '%Y-%m') AS mes, 'Membresías' AS linea,
             precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30)) AS monto
      FROM membresias
      UNION ALL
      SELECT DATE_FORMAT(fecha_venta, '%Y-%m'), 'Productos', total
      FROM ventas WHERE estado = 'Pagada'
      UNION ALL
      SELECT DATE_FORMAT(fecha_cita, '%Y-%m'), 'Nutrición', costo
      FROM nutricion WHERE estado_cita = 'Asistió'
      UNION ALL
      SELECT DATE_FORMAT(i.fecha_inscripcion, '%Y-%m'), 'Clases', c.precio
      FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase
      WHERE i.estado = 'Asistió'
      UNION ALL
      SELECT DATE_FORMAT(hora_entrada, '%Y-%m'), 'Parqueo', monto
      FROM parqueos) AS movimientos
GROUP BY mes;

-- Vista 3: Ocupación de clases grupales.
CREATE OR REPLACE VIEW v_ocupacion_clases AS
SELECT c.id_clase, c.nombre_clase, c.tipo_clase, c.hora_inicio,
       CONCAT(e.nombre, ' ', e.apellido) AS instructor,
       c.capacidad,
       COUNT(s.fecha_inscripcion)                       AS sesiones,
       COALESCE(SUM(s.reservas), 0)                     AS reservas,
       ROUND(COALESCE(AVG(s.reservas), 0), 1)           AS promedio_por_sesion,
       COALESCE(MAX(s.reservas), 0)                     AS maximo_por_sesion,
       ROUND(COALESCE(AVG(s.reservas), 0) * 100 / c.capacidad, 1) AS pct_ocupacion,
       COALESCE(SUM(s.asistencias), 0)                  AS asistencias
FROM clases c
JOIN empleados e ON e.id_empleado = c.id_empleado
LEFT JOIN (SELECT id_clase, fecha_inscripcion,
                  COUNT(*) AS reservas,
                  SUM(estado = 'Asistió') AS asistencias
           FROM inscripciones
           WHERE estado <> 'Cancelada'
           GROUP BY id_clase, fecha_inscripcion) AS s ON s.id_clase = c.id_clase
GROUP BY c.id_clase, c.nombre_clase, c.tipo_clase, c.hora_inicio, e.nombre, e.apellido, c.capacidad;

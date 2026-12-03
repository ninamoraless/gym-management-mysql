-- Gimnasio Hércules 2030
-- Junta Directiva - consultas estratégicas

USE gimnasio_hercules_2030;

-- E1. ¿Cuáles son los servicios más rentables?
SELECT servicio, ingresos,
       ROUND(ingresos * 100 / (SELECT SUM(total) FROM v_ingresos_mensuales), 1) AS pct_del_total
FROM (SELECT CONCAT('Membresía ', nombre_membresia) AS servicio,
             SUM(precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30))) AS ingresos
      FROM membresias GROUP BY nombre_membresia
      UNION ALL
      SELECT CONCAT('Productos - ', p.categoria), SUM(v.total)
      FROM ventas v JOIN productos p ON p.id_producto = v.id_producto
      WHERE v.estado = 'Pagada' GROUP BY p.categoria
      UNION ALL
      SELECT 'Nutrición', SUM(costo) FROM nutricion WHERE estado_cita = 'Asistió'
      UNION ALL
      SELECT 'Clases grupales', SUM(c.precio)
      FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase WHERE i.estado = 'Asistió'
      UNION ALL
      SELECT 'Parqueo', SUM(monto) FROM parqueos) AS servicios
ORDER BY ingresos DESC
LIMIT 5;

-- E2. ¿Qué servicios generan menos ingresos?
SELECT servicio, ingresos, usos, ROUND(ingresos / usos, 2) AS ingreso_por_uso
FROM (SELECT 'Clases grupales' AS servicio, SUM(c.precio) AS ingresos, COUNT(*) AS usos
      FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase WHERE i.estado = 'Asistió'
      UNION ALL SELECT 'Parqueo', SUM(monto), COUNT(*) FROM parqueos
      UNION ALL SELECT 'Nutrición', SUM(costo), COUNT(*) FROM nutricion WHERE estado_cita = 'Asistió'
      UNION ALL SELECT 'Casilleros (sin tarifa)', 0, COUNT(*) FROM casilleros WHERE estado = 'Ocupado'
      UNION ALL SELECT 'Uso de equipos (sin tarifa)', 0, COUNT(*) FROM uso_equipos) AS s
ORDER BY ingresos ASC, usos DESC;

-- E3. ¿Cuáles son los clientes de mayor valor económico?
SELECT c.id_cliente, CONCAT(c.nombre, ' ', c.apellido) AS cliente, c.estado,
       g.valor_total
FROM (SELECT id_cliente, SUM(monto) AS valor_total
      FROM (SELECT id_cliente, precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30)) AS monto FROM membresias
            UNION ALL SELECT id_cliente, total FROM ventas WHERE estado = 'Pagada'
            UNION ALL SELECT id_cliente, costo FROM nutricion WHERE estado_cita = 'Asistió'
            UNION ALL SELECT i.id_cliente, c.precio FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase WHERE i.estado = 'Asistió'
            UNION ALL SELECT id_cliente, monto FROM parqueos) AS m
      GROUP BY id_cliente) AS g
JOIN clientes c ON c.id_cliente = g.id_cliente
ORDER BY g.valor_total DESC
LIMIT 10;

-- E3b. Concentración: participación del 10 % de clientes de mayor valor
SELECT COUNT(*) AS clientes_top_10, SUM(valor) AS ingresos_top_10,
       ROUND(SUM(valor) * 100 / (SELECT SUM(total) FROM v_ingresos_mensuales), 1) AS pct_ingresos
FROM (SELECT id_cliente, SUM(monto) AS valor
      FROM (SELECT id_cliente, precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30)) AS monto FROM membresias
            UNION ALL SELECT id_cliente, total FROM ventas WHERE estado = 'Pagada'
            UNION ALL SELECT id_cliente, costo FROM nutricion WHERE estado_cita = 'Asistió'
            UNION ALL SELECT i.id_cliente, c.precio FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase WHERE i.estado = 'Asistió'
            UNION ALL SELECT id_cliente, monto FROM parqueos) AS m
      GROUP BY id_cliente
      ORDER BY valor DESC
      LIMIT 100) AS top;

-- E4. ¿Qué línea de negocio genera más ingresos?
SELECT 'Membresías' AS linea, SUM(membresias) AS ingresos FROM v_ingresos_mensuales
UNION ALL SELECT 'Venta de productos', SUM(productos) FROM v_ingresos_mensuales
UNION ALL SELECT 'Nutrición', SUM(nutricion) FROM v_ingresos_mensuales
UNION ALL SELECT 'Clases grupales', SUM(clases) FROM v_ingresos_mensuales
UNION ALL SELECT 'Parqueo', SUM(parqueo) FROM v_ingresos_mensuales
ORDER BY ingresos DESC;

-- E5. ¿Qué productos generan mayor utilidad?
SELECT p.nombre_producto, p.categoria, SUM(v.cantidad) AS unidades,
       SUM(v.total) AS ingresos,
       SUM(v.cantidad * p.costo) AS costo_total,
       SUM(v.total - v.cantidad * p.costo) AS utilidad,
       ROUND(SUM(v.total - v.cantidad * p.costo) * 100 / SUM(v.total), 1) AS margen_pct
FROM ventas v
JOIN productos p ON p.id_producto = v.id_producto
WHERE v.estado = 'Pagada'
GROUP BY p.id_producto, p.nombre_producto, p.categoria
ORDER BY utilidad DESC
LIMIT 10;

-- E5b. Utilidad por categoría
SELECT p.categoria, SUM(v.total) AS ingresos,
       SUM(v.total - v.cantidad * p.costo) AS utilidad
FROM ventas v JOIN productos p ON p.id_producto = v.id_producto
WHERE v.estado = 'Pagada'
GROUP BY p.categoria
ORDER BY utilidad DESC;

-- E6. ¿Qué meses presentan mejor desempeño financiero? (venta de productos)
SELECT DATE_FORMAT(fecha_venta, '%Y-%m') AS mes,
       COUNT(DISTINCT id_cliente, fecha_venta) AS compras,
       SUM(total) AS ingresos
FROM ventas
WHERE estado = 'Pagada' AND fecha_venta < '2026-06-01'   -- junio de 2026 está incompleto
GROUP BY DATE_FORMAT(fecha_venta, '%Y-%m')
ORDER BY ingresos DESC;

-- E6b. Comparación del promedio mensual de ventas: 2025 contra 2026
SELECT YEAR(fecha_venta) AS anio,
       COUNT(DISTINCT DATE_FORMAT(fecha_venta, '%Y-%m')) AS meses,
       ROUND(SUM(total) / COUNT(DISTINCT DATE_FORMAT(fecha_venta, '%Y-%m')), 0) AS ingreso_promedio_mes,
       ROUND(COUNT(DISTINCT id_cliente, fecha_venta) / COUNT(DISTINCT DATE_FORMAT(fecha_venta, '%Y-%m')), 0) AS compras_por_mes,
       ROUND(SUM(total) / COUNT(DISTINCT id_cliente, fecha_venta), 0) AS ticket_promedio
FROM ventas
WHERE estado = 'Pagada' AND fecha_venta < '2026-06-01'
GROUP BY YEAR(fecha_venta);

-- E7. ¿Qué servicios suelen adquirirse juntos?
SELECT a.categoria AS categoria_a, b.categoria AS categoria_b, COUNT(*) AS compras_juntas
FROM (SELECT DISTINCT v.id_cliente, v.fecha_venta, p.categoria
      FROM ventas v JOIN productos p ON p.id_producto = v.id_producto) a
JOIN (SELECT DISTINCT v.id_cliente, v.fecha_venta, p.categoria
      FROM ventas v JOIN productos p ON p.id_producto = v.id_producto) b
  ON b.id_cliente = a.id_cliente AND b.fecha_venta = a.fecha_venta AND a.categoria < b.categoria
GROUP BY a.categoria, b.categoria
ORDER BY compras_juntas DESC
LIMIT 8;

-- E7b. Servicios usados por un mismo cliente (adopción cruzada)
SELECT SUM(id_cliente IN (SELECT id_cliente FROM ventas WHERE estado = 'Pagada'))     AS compran_productos,
       SUM(id_cliente IN (SELECT id_cliente FROM nutricion WHERE estado_cita = 'Asistió')) AS asisten_nutricion,
       SUM(id_cliente IN (SELECT id_cliente FROM inscripciones WHERE estado = 'Asistió')) AS asisten_clases,
       SUM(id_cliente IN (SELECT id_cliente FROM parqueos))                          AS usan_parqueo,
       SUM(id_cliente IN (SELECT id_cliente FROM casilleros))                        AS tienen_casillero,
       COUNT(*) AS total_clientes
FROM clientes;

-- E8. ¿Qué membresías tienen mayor demanda?
SELECT nombre_membresia, precio AS precio_mensual, COUNT(*) AS contratos,
       ROUND(COUNT(*) * 100 / (SELECT COUNT(*) FROM membresias), 1) AS pct_demanda,
       SUM(precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30))) AS ingresos,
       ROUND(SUM(precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30))) * 100 /
             (SELECT SUM(precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30))) FROM membresias), 1) AS pct_ingresos
FROM membresias
GROUP BY nombre_membresia, precio
ORDER BY ingresos DESC;

-- E9. ¿Qué promociones podrían implementarse? (segmentación de clientes)
SELECT promocion, COUNT(*) AS clientes
FROM (SELECT c.id_cliente,
             CASE WHEN m.estado = 'Vencida' OR m.fecha_vencimiento < '2026-06-04'
                       THEN '1. Renovación: descuento por renovar la membresía'
                  WHEN m.nombre_membresia IN ('Básica', 'Plus')
                       THEN '2. Mejora de plan: precio especial para pasar a Premium'
                  WHEN NOT EXISTS (SELECT 1 FROM nutricion n
                                   WHERE n.id_cliente = c.id_cliente AND n.estado_cita = 'Asistió')
                       THEN '3. Paquete: membresía + primera cita de nutrición'
                  ELSE '4. Fidelización: beneficios por referir amigos' END AS promocion
      FROM clientes c JOIN membresias m ON m.id_cliente = c.id_cliente
      WHERE c.estado = 'Activo') AS seg
GROUP BY promocion
ORDER BY promocion;

-- E10. ¿Qué clases presentan sobreocupación?
SELECT nombre_clase, hora_inicio, capacidad, promedio_por_sesion, maximo_por_sesion, pct_ocupacion,
       CASE WHEN maximo_por_sesion > capacidad THEN 'Sobreocupada'
            WHEN pct_ocupacion >= 80 THEN 'Cupo casi lleno'
            WHEN pct_ocupacion >= 50 THEN 'Ocupación media'
            ELSE 'Baja ocupación' END AS diagnostico
FROM v_ocupacion_clases
ORDER BY pct_ocupacion DESC;

-- E11. ¿Qué horarios requieren ampliación? Ocupación por franja horaria
SELECT CASE WHEN hora_inicio < '09:00:00' THEN '1. 06:00 a 08:59'
            WHEN hora_inicio < '12:00:00' THEN '2. 09:00 a 11:59'
            WHEN hora_inicio < '17:00:00' THEN '3. 12:00 a 16:59'
            ELSE '4. 17:00 a 19:59' END AS franja,
       COUNT(*) AS clases, SUM(capacidad) AS cupos_por_dia,
       ROUND(SUM(promedio_por_sesion), 1) AS reservas_promedio_por_dia,
       ROUND(SUM(promedio_por_sesion) * 100 / SUM(capacidad), 1) AS pct_ocupacion
FROM v_ocupacion_clases
GROUP BY franja
ORDER BY franja;

-- E11b. Afluencia a las instalaciones por hora (uso de equipos)
SELECT HOUR(fecha_uso) AS hora, COUNT(*) AS usos
FROM uso_equipos
GROUP BY HOUR(fecha_uso)
ORDER BY usos DESC, hora;

-- E12. ¿Qué equipos son más utilizados?
SELECT q.tipo_equipo, COUNT(DISTINCT q.id_equipo) AS equipos, COUNT(u.id_uso) AS usos,
       SUM(u.duracion_min) AS minutos,
       ROUND(COUNT(u.id_uso) / COUNT(DISTINCT q.id_equipo), 0) AS usos_por_equipo
FROM equipos q
LEFT JOIN uso_equipos u ON u.id_equipo = q.id_equipo
GROUP BY q.tipo_equipo
ORDER BY minutos DESC;

-- E12b. Los 10 equipos con más minutos de uso
SELECT q.nombre_equipo, q.tipo_equipo, q.estado, COUNT(u.id_uso) AS usos,
       SUM(u.duracion_min) AS minutos
FROM equipos q
JOIN uso_equipos u ON u.id_equipo = q.id_equipo
GROUP BY q.id_equipo, q.nombre_equipo, q.tipo_equipo, q.estado
ORDER BY minutos DESC
LIMIT 10;

-- E13. ¿Qué nutricionista atiende más clientes?
SELECT CONCAT(e.nombre, ' ', e.apellido) AS nutricionista,
       COUNT(DISTINCT n.id_cliente) AS clientes_atendidos,
       COUNT(*) AS citas_atendidas, SUM(n.costo) AS ingresos
FROM nutricion n
JOIN empleados e ON e.id_empleado = n.id_empleado
WHERE n.estado_cita = 'Asistió'
GROUP BY e.id_empleado, e.nombre, e.apellido
ORDER BY clientes_atendidos DESC, ingresos DESC;

-- E14. ¿Cuál es la tasa de asistencia a citas? (citas ya realizadas o perdidas)
SELECT COALESCE(nutricionista, 'TOTAL GENERAL') AS nutricionista,
       COUNT(*) AS citas,
       SUM(estado_cita = 'Asistió')    AS asistidas,
       SUM(estado_cita = 'No asistió') AS inasistencias,
       SUM(estado_cita = 'Cancelada')  AS canceladas,
       ROUND(SUM(estado_cita = 'Asistió') * 100 / COUNT(*), 1) AS tasa_asistencia_pct,
       ROUND(SUM(estado_cita = 'Asistió') * 100 /
             NULLIF(SUM(estado_cita IN ('Asistió', 'No asistió')), 0), 1) AS tasa_sin_canceladas_pct
FROM (SELECT CONCAT(e.nombre, ' ', e.apellido) AS nutricionista, n.estado_cita
      FROM nutricion n JOIN empleados e ON e.id_empleado = n.id_empleado
      WHERE n.estado_cita <> 'Programada') AS citas
GROUP BY nutricionista WITH ROLLUP;

-- E15. Indicadores clave para decidir cómo aumentar los ingresos del próximo año
SELECT indicador, valor FROM (
    SELECT 1 AS orden, 'Ingresos efectivos del período (₡)' AS indicador,
           (SELECT SUM(total) FROM v_ingresos_mensuales) AS valor
    UNION ALL SELECT 2, 'Participación de productos y membresías en los ingresos (%)',
           (SELECT ROUND((SUM(productos) + SUM(membresias)) * 100 / SUM(total), 1) FROM v_ingresos_mensuales)
    UNION ALL SELECT 3, 'Variación del ingreso mensual por ventas, 2026 contra 2025 (%)',
           (SELECT ROUND((a26.p - a25.p) * 100 / a25.p, 1)
            FROM (SELECT SUM(total) / 12 AS p FROM ventas WHERE estado = 'Pagada' AND YEAR(fecha_venta) = 2025) a25,
                 (SELECT SUM(total) / 5 AS p FROM ventas WHERE estado = 'Pagada'
                   AND fecha_venta BETWEEN '2026-01-01' AND '2026-05-31') a26)
    UNION ALL SELECT 4, 'Membresías nuevas iniciadas en 2026',
           (SELECT COUNT(*) FROM membresias WHERE YEAR(fecha_inicio) = 2026)
    UNION ALL SELECT 5, 'Clientes activos con membresía vigente',
           (SELECT COUNT(*) FROM v_clientes_activos)
    UNION ALL SELECT 6, 'Ocupación promedio de las clases por sesión (%)',
           (SELECT ROUND(AVG(pct_ocupacion), 1) FROM v_ocupacion_clases)
    UNION ALL SELECT 7, 'Tasa de asistencia a nutrición sin cancelaciones (%)',
           (SELECT ROUND(SUM(estado_cita = 'Asistió') * 100 / SUM(estado_cita IN ('Asistió', 'No asistió')), 1) FROM nutricion)
    UNION ALL SELECT 8, 'Monto de ventas pendientes de cobro (₡)',
           (SELECT SUM(total) FROM ventas WHERE estado = 'Pendiente')
) AS kpi
ORDER BY orden;

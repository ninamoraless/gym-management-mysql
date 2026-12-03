-- Gimnasio Hércules 2030
-- Gerente Financiero - 5 consultas de agrupación

USE gimnasio_hercules_2030;

-- 4.1 Ingresos por servicio            [COUNT, SUM, AVG, MIN, MAX, GROUP BY]
SELECT servicio, COUNT(*) AS transacciones, SUM(monto) AS ingresos,
       ROUND(AVG(monto), 2) AS promedio, MIN(monto) AS minimo, MAX(monto) AS maximo
FROM (SELECT 'Membresías' AS servicio,
             precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30)) AS monto
      FROM membresias
      UNION ALL SELECT 'Venta de productos', total FROM ventas WHERE estado = 'Pagada'
      UNION ALL SELECT 'Nutrición', costo FROM nutricion WHERE estado_cita = 'Asistió'
      UNION ALL SELECT 'Clases grupales', c.precio
                FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase
                WHERE i.estado = 'Asistió'
      UNION ALL SELECT 'Parqueo', monto FROM parqueos) AS ingresos
GROUP BY servicio
ORDER BY ingresos DESC;

-- 4.2 Ventas por categoría con más de ₡50 millones        [SUM, GROUP BY, HAVING]
SELECT p.categoria, SUM(v.cantidad) AS unidades, SUM(v.total) AS ingresos
FROM ventas v
JOIN productos p ON p.id_producto = v.id_producto
WHERE v.estado = 'Pagada'
GROUP BY p.categoria
HAVING SUM(v.total) > 50000000
ORDER BY ingresos DESC;

-- 4.3 Promedio mensual de clientes que compran y ticket promedio [COUNT DISTINCT, AVG]
SELECT DATE_FORMAT(fecha_venta, '%Y-%m') AS mes,
       COUNT(DISTINCT id_cliente) AS clientes_que_compran,
       COUNT(*) AS productos_vendidos,
       ROUND(AVG(total), 2) AS promedio_por_producto
FROM ventas
WHERE estado = 'Pagada'
GROUP BY DATE_FORMAT(fecha_venta, '%Y-%m')
ORDER BY mes;

-- 4.4 Productos más vendidos (unidades)                   [SUM, GROUP BY, ORDER BY]
SELECT p.id_producto, p.nombre_producto, p.categoria,
       SUM(v.cantidad) AS unidades_vendidas, SUM(v.total) AS ingresos
FROM ventas v
JOIN productos p ON p.id_producto = v.id_producto
WHERE v.estado = 'Pagada'
GROUP BY p.id_producto, p.nombre_producto, p.categoria
ORDER BY unidades_vendidas DESC
LIMIT 10;

-- 4.5 Desempeño por nutricionista con al menos 150 citas atendidas
SELECT CONCAT(e.nombre, ' ', e.apellido) AS nutricionista,
       COUNT(*) AS citas_atendidas, SUM(n.costo) AS ingresos,
       ROUND(AVG(n.costo), 2) AS costo_promedio,
       MIN(n.fecha_cita) AS primera_cita, MAX(n.fecha_cita) AS ultima_cita
FROM nutricion n
JOIN empleados e ON e.id_empleado = n.id_empleado
WHERE n.estado_cita = 'Asistió'
GROUP BY e.id_empleado, e.nombre, e.apellido
HAVING COUNT(*) >= 150
ORDER BY ingresos DESC;

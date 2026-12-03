-- Gimnasio Hércules 2030
-- Director Comercial - 5 subconsultas

USE gimnasio_hercules_2030;

-- 5.1 Clientes que gastan en productos más que el promedio
SELECT v.id_cliente, CONCAT(c.nombre, ' ', c.apellido) AS cliente, SUM(v.total) AS gasto
FROM ventas v
JOIN clientes c ON c.id_cliente = v.id_cliente
WHERE v.estado = 'Pagada'
GROUP BY v.id_cliente, c.nombre, c.apellido
HAVING SUM(v.total) > (SELECT AVG(g.gasto)
                       FROM (SELECT SUM(total) AS gasto FROM ventas
                             WHERE estado = 'Pagada' GROUP BY id_cliente) AS g)
ORDER BY gasto DESC;

-- 5.2 Productos con ventas superiores al promedio por producto
SELECT p.nombre_producto, p.categoria, SUM(v.total) AS ingresos
FROM ventas v
JOIN productos p ON p.id_producto = v.id_producto
WHERE v.estado = 'Pagada'
GROUP BY p.id_producto, p.nombre_producto, p.categoria
HAVING SUM(v.total) > (SELECT AVG(t.ingresos)
                       FROM (SELECT SUM(total) AS ingresos FROM ventas
                             WHERE estado = 'Pagada' GROUP BY id_producto) AS t)
ORDER BY ingresos DESC;

-- 5.3 Clases con ocupación promedio por sesión superior a la media
SELECT c.nombre_clase, c.capacidad, s.prom_por_sesion,
       ROUND(s.prom_por_sesion * 100 / c.capacidad, 1) AS pct_ocupacion
FROM clases c
JOIN (SELECT id_clase, AVG(reservas) AS prom_por_sesion
            FROM (SELECT id_clase, fecha_inscripcion, COUNT(*) AS reservas
                  FROM inscripciones WHERE estado <> 'Cancelada'
                  GROUP BY id_clase, fecha_inscripcion) AS ses
            GROUP BY id_clase) AS s ON s.id_clase = c.id_clase
WHERE s.prom_por_sesion * 100 / c.capacidad >
      (SELECT AVG(x.reservas * 100 / x.capacidad)
       FROM (SELECT i.id_clase, i.fecha_inscripcion, COUNT(*) AS reservas, MAX(cl.capacidad) AS capacidad
             FROM inscripciones i JOIN clases cl ON cl.id_clase = i.id_clase
             WHERE i.estado <> 'Cancelada'
             GROUP BY i.id_clase, i.fecha_inscripcion) AS x)
ORDER BY pct_ocupacion DESC;

-- 5.4 Nutricionistas con ingresos superiores al promedio
SELECT CONCAT(e.nombre, ' ', e.apellido) AS nutricionista, SUM(n.costo) AS ingresos
FROM nutricion n
JOIN empleados e ON e.id_empleado = n.id_empleado
WHERE n.estado_cita = 'Asistió'
GROUP BY e.id_empleado, e.nombre, e.apellido
HAVING SUM(n.costo) > (SELECT AVG(t.ingresos)
                       FROM (SELECT SUM(costo) AS ingresos FROM nutricion
                             WHERE estado_cita = 'Asistió' GROUP BY id_empleado) AS t)
ORDER BY ingresos DESC;

-- 5.5 Clientes que gastan en productos más que el promedio de su mismo plan
SELECT g.id_cliente, g.nombre_membresia, g.gasto
FROM (SELECT v.id_cliente, m.nombre_membresia, SUM(v.total) AS gasto
      FROM ventas v
      JOIN membresias m ON m.id_cliente = v.id_cliente
      WHERE v.estado = 'Pagada'
      GROUP BY v.id_cliente, m.nombre_membresia) AS g
WHERE g.gasto > (SELECT AVG(g2.gasto)
                 FROM (SELECT v2.id_cliente, m2.nombre_membresia, SUM(v2.total) AS gasto
                       FROM ventas v2
                       JOIN membresias m2 ON m2.id_cliente = v2.id_cliente
                       WHERE v2.estado = 'Pagada'
                       GROUP BY v2.id_cliente, m2.nombre_membresia) AS g2
                 WHERE g2.nombre_membresia = g.nombre_membresia)
ORDER BY g.nombre_membresia, g.gasto DESC;

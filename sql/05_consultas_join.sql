-- Gimnasio Hércules 2030
-- Gerente de Operaciones - 10 consultas con JOIN

USE gimnasio_hercules_2030;

-- 3.1 Clientes y sus membresías                           [JOIN]
SELECT c.id_cliente, CONCAT(c.nombre, ' ', c.apellido) AS cliente,
       m.nombre_membresia, m.precio, m.fecha_inicio, m.fecha_vencimiento, m.estado
FROM clientes c
JOIN membresias m ON m.id_cliente = c.id_cliente
ORDER BY c.id_cliente;

-- 3.2 Clientes y citas nutricionales con su nutricionista [JOIN x2]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente,
       CONCAT(e.nombre, ' ', e.apellido) AS nutricionista,
       n.fecha_cita, n.estado_cita, n.costo
FROM nutricion n
JOIN clientes c  ON c.id_cliente = n.id_cliente
JOIN empleados e ON e.id_empleado = n.id_empleado
ORDER BY n.fecha_cita;

-- 3.3 Clientes y clases grupales con su instructor        [JOIN x3]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente, cl.nombre_clase,
       i.fecha_inscripcion, cl.hora_inicio, i.estado,
       CONCAT(e.nombre, ' ', e.apellido) AS instructor
FROM inscripciones i
JOIN clientes c  ON c.id_cliente = i.id_cliente
JOIN clases cl   ON cl.id_clase = i.id_clase
JOIN empleados e ON e.id_empleado = cl.id_empleado
ORDER BY i.fecha_inscripcion, cl.hora_inicio;

-- 3.4 Clientes y productos adquiridos                     [JOIN x2]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente, p.nombre_producto, p.categoria,
       v.cantidad, v.fecha_venta, v.total, v.estado
FROM ventas v
JOIN clientes c  ON c.id_cliente = v.id_cliente
JOIN productos p ON p.id_producto = v.id_producto
ORDER BY v.fecha_venta;

-- 3.5 Clientes y casilleros asignados                     [JOIN]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente, ca.numero_casillero, ca.ubicacion
FROM casilleros ca
JOIN clientes c ON c.id_cliente = ca.id_cliente
ORDER BY ca.numero_casillero;

-- 3.6 Todos los casilleros y su cliente (incluye los libres) [LEFT JOIN]
SELECT ca.numero_casillero, ca.ubicacion, ca.estado,
       COALESCE(CONCAT(c.nombre, ' ', c.apellido), 'Sin asignar') AS cliente
FROM casilleros ca
LEFT JOIN clientes c ON c.id_cliente = ca.id_cliente
ORDER BY ca.numero_casillero;

-- 3.7 Clientes que nunca han asistido a una cita de nutrición [LEFT JOIN + IS NULL]
SELECT c.id_cliente, CONCAT(c.nombre, ' ', c.apellido) AS cliente, c.telefono
FROM clientes c
LEFT JOIN nutricion n ON n.id_cliente = c.id_cliente AND n.estado_cita = 'Asistió'
WHERE n.id_nutricion IS NULL
ORDER BY c.id_cliente;

-- 3.8 Clientes y uso del parqueo                          [JOIN]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente, p.numero_espacio,
       p.hora_entrada, p.hora_salida, p.monto
FROM parqueos p
JOIN clientes c ON c.id_cliente = p.id_cliente
ORDER BY p.hora_entrada;

-- 3.9 Clientes y equipos utilizados                       [JOIN x2]
SELECT CONCAT(c.nombre, ' ', c.apellido) AS cliente, e.nombre_equipo, e.tipo_equipo,
       u.fecha_uso, u.duracion_min
FROM uso_equipos u
JOIN clientes c ON c.id_cliente = u.id_cliente
JOIN equipos e  ON e.id_equipo = u.id_equipo
ORDER BY u.fecha_uso;

-- 3.10 Equipos con su responsable de mantenimiento y número de usos [JOIN + LEFT JOIN]
SELECT q.nombre_equipo, q.tipo_equipo, q.estado,
       CONCAT(e.nombre, ' ', e.apellido) AS responsable, COUNT(u.id_uso) AS usos
FROM equipos q
JOIN empleados e ON e.id_empleado = q.id_empleado
LEFT JOIN uso_equipos u ON u.id_equipo = q.id_equipo
GROUP BY q.id_equipo, q.nombre_equipo, q.tipo_equipo, q.estado, e.nombre, e.apellido
ORDER BY usos DESC, q.nombre_equipo;

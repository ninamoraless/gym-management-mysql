-- Gimnasio Hércules 2030
-- Gerente de Servicio al Cliente - 10 consultas básicas

USE gimnasio_hercules_2030;

-- 2.1 Clientes registrados este año (2026)                [BETWEEN, ORDER BY]
SELECT id_cliente, nombre, apellido, correo, fecha_registro
FROM clientes
WHERE fecha_registro BETWEEN '2026-01-01' AND '2026-12-31'
ORDER BY fecha_registro;

-- 2.2 Clientes cuyo apellido inicia con M                 [LIKE, ORDER BY]
SELECT id_cliente, nombre, apellido, telefono, correo
FROM clientes
WHERE apellido LIKE 'M%'
ORDER BY apellido, nombre;

-- 2.3 Clientes con membresía Premium                      [DISTINCT, WHERE]
SELECT DISTINCT id_cliente, nombre_membresia, estado
FROM membresias
WHERE nombre_membresia = 'Premium'
ORDER BY id_cliente;

-- 2.4 Clientes registrados entre dos fechas (primer semestre de 2025) [BETWEEN]
SELECT id_cliente, nombre, apellido, fecha_registro
FROM clientes
WHERE fecha_registro BETWEEN '2025-01-01' AND '2025-06-30'
ORDER BY fecha_registro;

-- 2.5 Planes de membresía que ofrece el gimnasio          [DISTINCT, ORDER BY]
SELECT DISTINCT nombre_membresia, tipo, precio
FROM membresias
ORDER BY precio;

-- 2.6 Clientes suspendidos o inactivos (campaña de recuperación) [WHERE, ORDER BY]
SELECT id_cliente, nombre, apellido, telefono, correo, estado
FROM clientes
WHERE estado IN ('Suspendido', 'Inactivo')
ORDER BY estado, apellido;

-- 2.7 Productos con precio entre ₡5 000 y ₡10 000         [BETWEEN, ORDER BY]
SELECT id_producto, nombre_producto, categoria, precio
FROM productos
WHERE precio BETWEEN 5000 AND 10000
ORDER BY precio DESC;

-- 2.8 Membresías vencidas (campaña de renovación)         [WHERE, ORDER BY]
SELECT id_membresia, id_cliente, nombre_membresia, fecha_vencimiento
FROM membresias
WHERE estado = 'Vencida'
ORDER BY fecha_vencimiento DESC;

-- 2.9 Clientes nacidos entre 1990 y 1999 (segmentación por edad) [BETWEEN]
SELECT id_cliente, nombre, apellido, fecha_nacimiento,
       TIMESTAMPDIFF(YEAR, fecha_nacimiento, '2026-06-04') AS edad
FROM clientes
WHERE fecha_nacimiento BETWEEN '1990-01-01' AND '1999-12-31'
ORDER BY fecha_nacimiento;

-- 2.10 Clases de Yoga y Pilates (promoción de bienestar)   [LIKE, ORDER BY]
SELECT id_clase, nombre_clase, tipo_clase, hora_inicio, capacidad, precio
FROM clases
WHERE nombre_clase LIKE 'Yoga%' OR nombre_clase LIKE 'Pilates%'
ORDER BY hora_inicio;

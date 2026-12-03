-- Gimnasio Hércules 2030
-- Director de Tecnología - 2 procedimientos almacenados

USE gimnasio_hercules_2030;

DELIMITER $$

-- Procedimiento 1: registrar la venta de un producto.
CREATE PROCEDURE sp_registrar_venta(
    IN  p_id_cliente  INT,
    IN  p_id_producto INT,
    IN  p_cantidad    INT,
    IN  p_metodo_pago VARCHAR(20),
    OUT p_id_venta    INT,
    OUT p_total       DECIMAL(10,2))
BEGIN
    DECLARE v_existe_cliente INT DEFAULT 0;
    DECLARE v_precio DECIMAL(10,2);
    DECLARE v_stock  INT;
    DECLARE v_estado VARCHAR(20);

    -- Ante cualquier error se deshace todo y se devuelve el mismo error
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La cantidad debe ser mayor que cero.';
    END IF;
    IF p_metodo_pago NOT IN ('Efectivo', 'Tarjeta', 'Sinpe', 'Transferencia') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Método de pago no válido.';
    END IF;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_existe_cliente FROM clientes WHERE id_cliente = p_id_cliente;
    IF v_existe_cliente = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El cliente indicado no existe.';
    END IF;

    -- Se bloquea el producto para que dos ventas simultáneas no vendan la misma unidad
    SELECT precio, cantidad_stock, estado
      INTO v_precio, v_stock, v_estado
    FROM productos WHERE id_producto = p_id_producto FOR UPDATE;

    IF v_precio IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto indicado no existe.';
    END IF;
    IF v_estado = 'Descontinuado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El producto está descontinuado.';
    END IF;
    IF v_stock < p_cantidad THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inventario insuficiente para la cantidad solicitada.';
    END IF;

    SET p_total = v_precio * p_cantidad;

    INSERT INTO ventas (id_cliente, id_producto, cantidad, fecha_venta, total, metodo_pago, estado)
    VALUES (p_id_cliente, p_id_producto, p_cantidad, CURRENT_DATE, p_total, p_metodo_pago, 'Pagada');
    SET p_id_venta = LAST_INSERT_ID();

    UPDATE productos
       SET cantidad_stock = cantidad_stock - p_cantidad
     WHERE id_producto = p_id_producto;

    COMMIT;
END$$

-- Procedimiento 2: reporte de ingresos por período.
CREATE PROCEDURE sp_reporte_ingresos(IN p_inicio DATE, IN p_fin DATE)
BEGIN
    DECLARE v_total DECIMAL(14,2);

    IF p_inicio IS NULL OR p_fin IS NULL OR p_inicio > p_fin THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Rango de fechas inválido: la fecha inicial debe ser menor o igual a la final.';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_ingresos;
    CREATE TEMPORARY TABLE tmp_ingresos AS
    SELECT 'Membresías' AS linea_negocio, COUNT(*) AS transacciones,
           COALESCE(SUM(precio * GREATEST(1, CEIL(DATEDIFF(fecha_vencimiento, fecha_inicio) / 30))), 0) AS ingresos
    FROM membresias WHERE fecha_inicio BETWEEN p_inicio AND p_fin
    UNION ALL
    SELECT 'Venta de productos', COUNT(*), COALESCE(SUM(total), 0)
    FROM ventas WHERE estado = 'Pagada' AND fecha_venta BETWEEN p_inicio AND p_fin
    UNION ALL
    SELECT 'Nutrición', COUNT(*), COALESCE(SUM(costo), 0)
    FROM nutricion WHERE estado_cita = 'Asistió' AND DATE(fecha_cita) BETWEEN p_inicio AND p_fin
    UNION ALL
    SELECT 'Clases grupales', COUNT(*), COALESCE(SUM(c.precio), 0)
    FROM inscripciones i JOIN clases c ON c.id_clase = i.id_clase
    WHERE i.estado = 'Asistió' AND i.fecha_inscripcion BETWEEN p_inicio AND p_fin
    UNION ALL
    SELECT 'Parqueo', COUNT(*), COALESCE(SUM(monto), 0)
    FROM parqueos WHERE DATE(hora_entrada) BETWEEN p_inicio AND p_fin;

    SELECT SUM(ingresos) INTO v_total FROM tmp_ingresos;

    SELECT linea_negocio, transacciones, ingresos,
           ROUND(ingresos * 100 / NULLIF(v_total, 0), 2) AS porcentaje
    FROM tmp_ingresos
    ORDER BY ingresos DESC;

    SELECT p_inicio AS desde, p_fin AS hasta, v_total AS ingresos_totales;

    DROP TEMPORARY TABLE tmp_ingresos;
END$$

DELIMITER ;

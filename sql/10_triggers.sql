-- Gimnasio Hércules 2030
-- Gerente de Auditoría - 2 triggers

USE gimnasio_hercules_2030;

DELIMITER $$

-- Trigger 1: registra automáticamente cada venta en la bitácora
CREATE TRIGGER trg_ventas_bitacora
AFTER INSERT ON ventas
FOR EACH ROW
BEGIN
    INSERT INTO bitacora_ventas
        (id_venta, id_cliente, id_producto, cantidad, total, accion, usuario_bd)
    VALUES
        (NEW.id_venta, NEW.id_cliente, NEW.id_producto, NEW.cantidad, NEW.total,
         'INSERT', CURRENT_USER());
END$$

-- Trigger 2: evita el sobrecupo en una sesión de clase grupal
CREATE TRIGGER trg_inscripciones_sobrecupo
BEFORE INSERT ON inscripciones
FOR EACH ROW
BEGIN
    DECLARE v_capacidad INT;
    DECLARE v_reservas  INT;
    DECLARE v_msg VARCHAR(200);

    IF NEW.estado <> 'Cancelada' THEN
        -- FOR UPDATE bloquea la clase para que dos inscripciones simultáneas no ocupen el último cupo
        SELECT capacidad INTO v_capacidad
        FROM clases WHERE id_clase = NEW.id_clase FOR UPDATE;

        SELECT COUNT(*) INTO v_reservas
        FROM inscripciones
        WHERE id_clase = NEW.id_clase
          AND fecha_inscripcion = NEW.fecha_inscripcion
          AND estado <> 'Cancelada';

        IF v_reservas >= v_capacidad THEN
            SET v_msg = CONCAT('Sobrecupo: la sesión del ', NEW.fecha_inscripcion,
                               ' de la clase ', NEW.id_clase,
                               ' ya tiene sus ', v_capacidad, ' cupos ocupados.');
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
        END IF;
    END IF;
END$$

DELIMITER ;

-- Las ventas cargadas antes de existir el trigger se registran en la bitácora
INSERT INTO bitacora_ventas (id_venta, id_cliente, id_producto, cantidad, total, accion, usuario_bd, fecha_hora)
SELECT id_venta, id_cliente, id_producto, cantidad, total, 'CARGA_INICIAL', CURRENT_USER(), NOW()
FROM ventas
WHERE id_venta NOT IN (SELECT id_venta FROM bitacora_ventas);

-- Ajusta el contador de la bitácora después de la carga inicial
ALTER TABLE bitacora_ventas AUTO_INCREMENT = 1;

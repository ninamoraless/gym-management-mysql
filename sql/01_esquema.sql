-- Gimnasio Hércules 2030
-- Esquema de la base de datos (DDL)

DROP DATABASE IF EXISTS gimnasio_hercules_2030;
CREATE DATABASE gimnasio_hercules_2030
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE gimnasio_hercules_2030;

-- ---------------------------------------------------------------------
-- 1. Tablas independientes
-- ---------------------------------------------------------------------

-- CLIENTES: entidad central del modelo. Un registro por persona.
CREATE TABLE clientes (
    id_cliente       INT AUTO_INCREMENT,
    cedula           VARCHAR(20)  NOT NULL,
    nombre           VARCHAR(50)  NOT NULL,
    apellido         VARCHAR(50)  NOT NULL,
    fecha_nacimiento DATE         NOT NULL,
    telefono         VARCHAR(20)  NOT NULL,
    correo           VARCHAR(100) NOT NULL,
    direccion        VARCHAR(200) NULL,
    fecha_registro   DATE         NOT NULL DEFAULT (CURRENT_DATE),
    estado           VARCHAR(20)  NOT NULL DEFAULT 'Activo',
    CONSTRAINT pk_clientes PRIMARY KEY (id_cliente),
    CONSTRAINT uq_clientes_cedula UNIQUE (cedula),
    CONSTRAINT uq_clientes_correo UNIQUE (correo),
    CONSTRAINT ck_clientes_correo CHECK (correo LIKE '%_@_%._%'),
    CONSTRAINT ck_clientes_fechas CHECK (fecha_nacimiento < fecha_registro),
    CONSTRAINT ck_clientes_estado CHECK (estado IN ('Activo', 'Inactivo', 'Suspendido')),
    INDEX idx_clientes_apellido_nombre (apellido, nombre)
) ENGINE = InnoDB COMMENT = 'Entidad central: un registro por persona registrada en el gimnasio.';

-- EMPLEADOS: instructores, nutricionistas y personal de mantenimiento
CREATE TABLE empleados (
    id_empleado INT AUTO_INCREMENT,
    nombre      VARCHAR(50) NOT NULL,
    apellido    VARCHAR(50) NOT NULL,
    telefono    VARCHAR(20) NULL,
    rol         VARCHAR(30) NOT NULL,
    CONSTRAINT pk_empleados PRIMARY KEY (id_empleado),
    CONSTRAINT ck_empleados_rol CHECK (rol IN
        ('Instructor', 'Nutricionista', 'Administrativo', 'Recepcionista', 'Mantenimiento'))
) ENGINE = InnoDB COMMENT = 'Personal del gimnasio: instructores, nutricionistas y mantenimiento.';

-- PRODUCTOS: inventario de productos a la venta
CREATE TABLE productos (
    id_producto     INT AUTO_INCREMENT,
    nombre_producto VARCHAR(100)  NOT NULL,
    categoria       VARCHAR(50)   NOT NULL,
    descripcion     VARCHAR(200)  NULL,
    precio          DECIMAL(10,2) NOT NULL,
    costo           DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    cantidad_stock  INT           NOT NULL DEFAULT 0,
    marca           VARCHAR(50)   NULL,
    estado          VARCHAR(20)   NOT NULL DEFAULT 'Disponible',
    CONSTRAINT pk_productos PRIMARY KEY (id_producto),
    CONSTRAINT ck_productos_precio CHECK (precio >= 0),
    CONSTRAINT ck_productos_costo  CHECK (costo >= 0),
    CONSTRAINT ck_productos_stock  CHECK (cantidad_stock >= 0),
    CONSTRAINT ck_productos_estado CHECK (estado IN ('Disponible', 'Descontinuado'))
) ENGINE = InnoDB COMMENT = 'Inventario de productos a la venta, con precio de venta y costo.';

-- ---------------------------------------------------------------------
-- 2. Tablas dependientes
-- ---------------------------------------------------------------------

-- MEMBRESIAS: relación 1:N con CLIENTES; conserva el plan, el precio mensual y la duración pactados
CREATE TABLE membresias (
    id_membresia      INT AUTO_INCREMENT,
    id_cliente        INT           NOT NULL,
    nombre_membresia  VARCHAR(50)   NOT NULL,
    tipo              VARCHAR(20)   NOT NULL,
    precio            DECIMAL(10,2) NOT NULL,
    duracion_dias     INT           NOT NULL,
    fecha_inicio      DATE          NOT NULL,
    fecha_vencimiento DATE          NOT NULL,
    estado            VARCHAR(20)   NOT NULL DEFAULT 'Activa',
    CONSTRAINT pk_membresias PRIMARY KEY (id_membresia),
    CONSTRAINT fk_membresias_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT ck_membresias_tipo     CHECK (tipo IN ('Mensual', 'Trimestral', 'Anual')),
    CONSTRAINT ck_membresias_precio   CHECK (precio > 0),
    CONSTRAINT ck_membresias_duracion CHECK (duracion_dias > 0),
    CONSTRAINT ck_membresias_fechas   CHECK (fecha_vencimiento > fecha_inicio),
    CONSTRAINT ck_membresias_estado   CHECK (estado IN ('Activa', 'Vencida', 'Suspendida')),
    INDEX idx_membresias_estado_venc (estado, fecha_vencimiento)
) ENGINE = InnoDB COMMENT = 'Membresías adquiridas por los clientes (1:N).';

-- NUTRICION: citas entre un cliente y un nutricionista (N:M resuelta con esta tabla)
CREATE TABLE nutricion (
    id_nutricion               INT AUTO_INCREMENT,
    id_cliente                 INT           NOT NULL,
    id_empleado                INT           NOT NULL,
    peso                       DECIMAL(5,2)  NULL,  -- kilogramos
    altura                     DECIMAL(3,2)  NULL,  -- metros
    restricciones_alimentarias VARCHAR(200)  NULL,
    plan_alimenticio           TEXT          NULL,
    fecha_cita                 DATETIME      NOT NULL,
    estado_cita                VARCHAR(20)   NOT NULL DEFAULT 'Programada',
    costo                      DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_nutricion PRIMARY KEY (id_nutricion),
    CONSTRAINT fk_nutricion_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT fk_nutricion_empleados FOREIGN KEY (id_empleado)
        REFERENCES empleados (id_empleado),
    CONSTRAINT ck_nutricion_peso   CHECK (peso > 0),
    CONSTRAINT ck_nutricion_altura CHECK (altura BETWEEN 0.50 AND 2.50),
    CONSTRAINT ck_nutricion_estado CHECK (estado_cita IN
        ('Programada', 'Asistió', 'No asistió', 'Cancelada')),
    CONSTRAINT ck_nutricion_costo  CHECK (costo >= 0)
) ENGINE = InnoDB COMMENT = 'Citas de nutrición entre un cliente y un nutricionista, con estado y costo.';

-- CLASES: clases grupales; cada clase tiene un único instructor responsable (1:N)
CREATE TABLE clases (
    id_clase     INT AUTO_INCREMENT,
    id_empleado  INT           NOT NULL,
    nombre_clase VARCHAR(50)   NOT NULL,
    tipo_clase   VARCHAR(30)   NOT NULL,
    dia_semana   VARCHAR(10)   NULL,      -- NULL = se imparte todos los días
    hora_inicio  TIME          NOT NULL,
    duracion_min INT           NULL,
    capacidad    INT           NOT NULL,
    nivel        VARCHAR(20)   NULL,
    precio       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    estado       VARCHAR(20)   NOT NULL DEFAULT 'Activa',
    CONSTRAINT pk_clases PRIMARY KEY (id_clase),
    CONSTRAINT fk_clases_empleados FOREIGN KEY (id_empleado)
        REFERENCES empleados (id_empleado),
    CONSTRAINT ck_clases_dia CHECK (dia_semana IN
        ('Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo')),
    CONSTRAINT ck_clases_duracion  CHECK (duracion_min > 0),
    CONSTRAINT ck_clases_capacidad CHECK (capacidad > 0),
    CONSTRAINT ck_clases_nivel CHECK (nivel IN ('Principiante', 'Intermedio', 'Avanzado')),
    CONSTRAINT ck_clases_precio CHECK (precio >= 0),
    CONSTRAINT ck_clases_estado CHECK (estado IN ('Activa', 'Inactiva'))
) ENGINE = InnoDB COMMENT = 'Clases grupales; cada clase tiene un único instructor y una capacidad por sesión.';

-- INSCRIPCIONES: tabla intermedia N:M entre CLIENTES y CLASES.
CREATE TABLE inscripciones (
    id_inscripcion    INT AUTO_INCREMENT,
    id_cliente        INT         NOT NULL,
    id_clase          INT         NOT NULL,
    fecha_inscripcion DATE        NOT NULL DEFAULT (CURRENT_DATE),
    estado            VARCHAR(20) NOT NULL DEFAULT 'Reservada',
    CONSTRAINT pk_inscripciones PRIMARY KEY (id_inscripcion),
    CONSTRAINT fk_inscripciones_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT fk_inscripciones_clases FOREIGN KEY (id_clase)
        REFERENCES clases (id_clase),
    -- Un cliente no puede inscribirse dos veces en la misma sesión
    CONSTRAINT uq_inscripciones_cliente_sesion UNIQUE (id_cliente, id_clase, fecha_inscripcion),
    CONSTRAINT ck_inscripciones_estado CHECK (estado IN
        ('Reservada', 'Asistió', 'No asistió', 'Cancelada'))
) ENGINE = InnoDB COMMENT = 'Tabla intermedia N:M entre clientes y clases (una fila por sesión reservada).';

-- VENTAS: tabla intermedia N:M entre CLIENTES y PRODUCTOS (una fila por producto vendido)
CREATE TABLE ventas (
    id_venta    INT AUTO_INCREMENT,
    id_cliente  INT           NOT NULL,
    id_producto INT           NOT NULL,
    cantidad    INT           NOT NULL,
    fecha_venta DATE          NOT NULL DEFAULT (CURRENT_DATE),
    total       DECIMAL(10,2) NOT NULL,  -- monto cobrado: cantidad x precio vigente
    metodo_pago VARCHAR(20)   NOT NULL,
    estado      VARCHAR(20)   NOT NULL DEFAULT 'Pagada',
    CONSTRAINT pk_ventas PRIMARY KEY (id_venta),
    CONSTRAINT fk_ventas_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT fk_ventas_productos FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto),
    CONSTRAINT ck_ventas_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_ventas_total    CHECK (total >= 0),
    CONSTRAINT ck_ventas_metodo   CHECK (metodo_pago IN ('Efectivo', 'Tarjeta', 'Sinpe', 'Transferencia')),
    CONSTRAINT ck_ventas_estado   CHECK (estado IN ('Pagada', 'Pendiente', 'Anulada')),
    INDEX idx_ventas_fecha (fecha_venta)
) ENGINE = InnoDB COMMENT = 'Tabla intermedia N:M entre clientes y productos; total = monto cobrado.';

-- CASILLEROS: relación 1:1 con CLIENTES (id_cliente UNIQUE; NULL = libre)
CREATE TABLE casilleros (
    id_casillero     INT AUTO_INCREMENT,
    numero_casillero VARCHAR(10) NOT NULL,
    ubicacion        VARCHAR(30) NOT NULL,
    estado           VARCHAR(20) NOT NULL DEFAULT 'Disponible',
    id_cliente       INT         NULL,
    CONSTRAINT pk_casilleros PRIMARY KEY (id_casillero),
    CONSTRAINT uq_casilleros_numero  UNIQUE (numero_casillero),
    CONSTRAINT uq_casilleros_cliente UNIQUE (id_cliente),
    CONSTRAINT fk_casilleros_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT ck_casilleros_ubicacion CHECK (ubicacion IN ('Zona A', 'Zona B', 'Zona C')),
    CONSTRAINT ck_casilleros_estado CHECK (estado IN ('Disponible', 'Ocupado', 'En mantenimiento')),
    -- Un casillero está ocupado si y solo si tiene un cliente asignado
    CONSTRAINT ck_casilleros_asignacion CHECK (
        (estado = 'Ocupado' AND id_cliente IS NOT NULL) OR
        (estado <> 'Ocupado' AND id_cliente IS NULL))
) ENGINE = InnoDB COMMENT = 'Casilleros del gimnasio; relación 1:1 con clientes (id_cliente NULL = libre).';

-- PARQUEOS: cada registro es un uso del parqueo por parte de un cliente (1:N).
CREATE TABLE parqueos (
    id_parqueo     INT AUTO_INCREMENT,
    numero_espacio VARCHAR(10)   NOT NULL,
    tipo_vehiculo  VARCHAR(20)   NULL,
    estado         VARCHAR(20)   NOT NULL DEFAULT 'Ocupado',
    placa_vehiculo VARCHAR(10)   NULL,
    id_cliente     INT           NOT NULL,
    hora_entrada   DATETIME      NOT NULL,
    hora_salida    DATETIME      NULL,
    monto          DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_parqueos PRIMARY KEY (id_parqueo),
    CONSTRAINT fk_parqueos_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT ck_parqueos_tipo   CHECK (tipo_vehiculo IN ('Automóvil', 'Motocicleta')),
    CONSTRAINT ck_parqueos_estado CHECK (estado IN ('Ocupado', 'Disponible')),
    CONSTRAINT ck_parqueos_horas  CHECK (hora_salida IS NULL OR hora_salida > hora_entrada),
    CONSTRAINT ck_parqueos_estado_salida CHECK (
        (estado = 'Ocupado' AND hora_salida IS NULL) OR
        (estado = 'Disponible' AND hora_salida IS NOT NULL)),
    CONSTRAINT ck_parqueos_monto  CHECK (monto >= 0)
) ENGINE = InnoDB COMMENT = 'Cada registro es un uso del parqueo por parte de un cliente.';

-- EQUIPOS: inventario de máquinas; cada una tiene un responsable de mantenimiento (1:N)
CREATE TABLE equipos (
    id_equipo         INT AUTO_INCREMENT,
    id_empleado       INT          NOT NULL,
    nombre_equipo     VARCHAR(100) NOT NULL,
    tipo_equipo       VARCHAR(30)  NOT NULL,
    marca             VARCHAR(50)  NULL,
    modelo            VARCHAR(50)  NULL,
    fecha_adquisicion DATE         NULL,
    estado            VARCHAR(30)  NOT NULL DEFAULT 'Operativo',
    ubicacion         VARCHAR(50)  NOT NULL,
    CONSTRAINT pk_equipos PRIMARY KEY (id_equipo),
    CONSTRAINT fk_equipos_empleados FOREIGN KEY (id_empleado)
        REFERENCES empleados (id_empleado),
    CONSTRAINT ck_equipos_tipo CHECK (tipo_equipo IN
        ('Cardio', 'Fuerza', 'Pierna', 'Espalda', 'Pecho', 'Funcional')),
    CONSTRAINT ck_equipos_estado CHECK (estado IN
        ('Operativo', 'En mantenimiento', 'Fuera de servicio'))
) ENGINE = InnoDB COMMENT = 'Inventario de máquinas y equipos con su responsable de mantenimiento.';

-- USO_EQUIPOS: cada uso de un equipo por un cliente (equipos más utilizados)
CREATE TABLE uso_equipos (
    id_uso       INT AUTO_INCREMENT,
    id_cliente   INT      NOT NULL,
    id_equipo    INT      NOT NULL,
    fecha_uso    DATETIME NOT NULL,
    duracion_min INT      NOT NULL,
    CONSTRAINT pk_uso_equipos PRIMARY KEY (id_uso),
    CONSTRAINT fk_uso_equipos_clientes FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT fk_uso_equipos_equipos FOREIGN KEY (id_equipo)
        REFERENCES equipos (id_equipo),
    CONSTRAINT ck_uso_equipos_duracion CHECK (duracion_min > 0)
) ENGINE = InnoDB COMMENT = 'Registro de cada uso de un equipo por un cliente.';

-- BITACORA_VENTAS: auditoría de ventas; la alimenta el trigger trg_ventas_bitacora
CREATE TABLE bitacora_ventas (
    id_bitacora INT AUTO_INCREMENT,
    id_venta    INT           NOT NULL,
    id_cliente  INT           NOT NULL,
    id_producto INT           NOT NULL,
    cantidad    INT           NOT NULL,
    total       DECIMAL(10,2) NOT NULL,
    accion      VARCHAR(20)   NOT NULL DEFAULT 'INSERT',
    usuario_bd  VARCHAR(100)  NOT NULL,
    fecha_hora  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_bitacora_ventas PRIMARY KEY (id_bitacora),
    CONSTRAINT fk_bitacora_ventas FOREIGN KEY (id_venta)
        REFERENCES ventas (id_venta)
) ENGINE = InnoDB COMMENT = 'Bitácora de auditoría de ventas; la alimenta el trigger trg_ventas_bitacora.';

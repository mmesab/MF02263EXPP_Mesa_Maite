-- EJERCICIO 1:
-- 1.1 Diseñar e implementar la estructura de la base de datos creando las tablas, campos y relaciones necesarias.

-- 1.2 Crear un SCHEMA llamado hospital. 
CREATE SCHEMA hospital; 
SET search_path TO hospital;

-- 1.3 Definir los DOMAIN que permitan reutilizas restricciones comunes. 
-- Dominio para validar formatos de correos electronicos
CREATE DOMAIN email_domain AS VARCHAR(100)
CHECK(VALUE ~* '^[0-9]{9}$');

-- Dominio para validar reléfonos de España (9 dígitos)
CREATE DOMAIN telefono_domain AS VARCHAR(15)
CHECK (VALUE ~* '^[0-9]{9}$');

-- 1.4 Garantizar la integridad de los datos mediante las restricciones adecuadas.
-- Tabla: Especialidad
CREATE TABLE Especialidad (
	id_especialidad SERIAL PRIMARY KEY,
	nombre VARCHAR(100) NOT NULL UNIQUE
);

-- Tabla: ProfesionalSanitario
CREATE TABLE ProfesionalSanitario (
	id_profesional SERIAL PRIMARY KEY,
	dni VARCHAR(9) NOT NULL UNIQUE,
	nombre VARCHAR(50) NOT NULL, 
	apellidos VARCHAR(100) NOT NULL, 
	telefono telefono_domain, 
	email email_domain, 
	id_especialidad INT NOT NULL, 
	CONSTRAINT fk_profesional_especialidad FOREIGN KEY (id_especialidad)
		REFERENCES Especialidad(id_especialidad) ON DELETE RESTRICT
);

-- Tabla: Paciente
CREATE TABLE Paciente (
	id_paciente SERIAL PRIMARY KEY,
    dni VARCHAR(9) NOT NULL UNIQUE,
    nombre VARCHAR(50) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    telefono telefono_domain,
    email email_domain,
    CONSTRAINT chk_fecha_nac CHECK (fecha_nacimiento <= CURRENT_DATE)
);

-- Tabla: HistorialClinico
CREATE TABLE HistorialClinico (
	id_historial SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL UNIQUE, -- Relación 1:1 con Paciente
    fecha_apertura DATE DEFAULT CURRENT_DATE NOT NULL,
    observaciones TEXT,
    CONSTRAINT fk_historial_paciente FOREIGN KEY (id_paciente) 
        REFERENCES Paciente(id_paciente) ON DELETE CASCADE
);

-- Tabla: Cita
CREATE TABLE Cita (
	id_cita SERIAL PRIMARY KEY,
    id_paciente INT NOT NULL,
    id_profesional INT NOT NULL,
    fecha_hora TIMESTAMP NOT NULL,
    estado VARCHAR(20) DEFAULT 'Pendiente' NOT NULL,
    CONSTRAINT fk_cita_paciente FOREIGN KEY (id_paciente) REFERENCES Paciente(id_paciente),
    CONSTRAINT fk_cita_profesional FOREIGN KEY (id_profesional) REFERENCES ProfesionalSanitario(id_profesional),
    CONSTRAINT chk_estado_cita CHECK (estado IN ('Pendiente', 'Completada', 'Cancelada'))
);

-- Tabla: Planta
CREATE TABLE Planta (
	id_plante SERIAL PRIMARY KEY, 
	numero_planta INT NOT NULL UNIQUE, 
	nombre VARCHAR(50)
);

ALTER TABLE Planta RENAME COLUMN id_plante TO id_planta;

-- Tabla: Habitación
CREATE TABLE Habitacion (
    id_habitacion SERIAL PRIMARY KEY,
    numero_habitacion INT NOT NULL,
    id_planta INT NOT NULL,
    tipo VARCHAR(30) DEFAULT 'Individual',
    CONSTRAINT fk_habitacion_planta FOREIGN KEY (id_planta) REFERENCES Planta(id_planta),
    CONSTRAINT uq_habitacion_planta UNIQUE (numero_habitacion, id_planta)
);

-- Tabla: Tratamiento
CREATE TABLE Tratamiento (
	id_tratamiento SERIAL PRIMARY KEY, 
	nombre VARCHAR(100) NOT NULL, 
	descipcion TEXT, 
	coste DECIMAL (10,2) CHECK (coste >= 0)
);

-- Tabla: Ingreso (Hospitalizaciones)
CREATE TABLE Ingreso (
	id_ingreso SERIAL PRIMARY KEY, 
	id_historial INT NOT NULL, 
	id_habitacion INT NOT NULL, 
	id_tratamiento INT, 
	fecha_ingreso TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL, 
	fecha_alta TIMESTAMP,
	CONSTRAINT fk_ingreso_historial FOREIGN KEY (id_historial) REFERENCES HistorialClinico(id_historial),
    CONSTRAINT fk_ingreso_habitacion FOREIGN KEY (id_habitacion) REFERENCES Habitacion(id_habitacion),
    CONSTRAINT fk_ingreso_tratamiento FOREIGN KEY (id_tratamiento) REFERENCES Tratamiento(id_tratamiento),
    CONSTRAINT chk_fechas_ingreso CHECK (fecha_alta IS NULL OR fecha_alta >= fecha_ingreso)
);

-- 1.5 Optimizar la base de datos creando los indices que consideres necesarios. 

-- Índice para agilizar búsquedas de citas por fecha y hora: 
CREATE INDEX idx_cita_fecha ON Cita(fecha_hora); 

-- Índice para acelerar búsquedas de ingresos activos por habitación
CREATE INDEX idx_ingreso_habitacion ON Ingreso(id_habitacion) WHERE fecha_alta IS NULL;

-- 1.6 Crear una vista útil para el departamento de enfermería: 
CREATE VIEW v_enfermeria_pacientes_ingresados AS
SELECT 
    p.nombre AS nombre_paciente,
    p.apellidos AS apellidos_paciente,
    pl.numero_planta,
    h.numero_habitacion,
    i.fecha_ingreso,
    t.nombre AS tratamiento_actual,
    hc.observaciones AS historial_observaciones
FROM Ingreso i
JOIN HistorialClinico hc ON i.id_historial = hc.id_historial
JOIN Paciente p ON hc.id_paciente = p.id_paciente
JOIN Habitacion h ON i.id_habitacion = h.id_habitacion
JOIN Planta pl ON h.id_planta = pl.id_planta
LEFT JOIN Tratamiento t ON i.id_tratamiento = t.id_tratamiento
WHERE i.fecha_alta IS NULL; -- Solo ingresos activos

-- 1.7 Justificar brevemente las decisiones de diseño adoptadas: 
-- MODELADO EN 3FN: 
	-- Se han separado entidades como Especialidad, Planta y Tratamiento para evitar redundancias y anomalías de actualización. Las claves primarias autonuméricas (SERIAL) garantizan la unicidad sintáctica sin acoplar datos de negocio cambiantes.

-- INTEGRIDAD DE DATOS: 
	-- Se definieron restricciones de clave foránea (FOREIGN KEY), validaciones de dominio (formato de correo/teléfono) y cláusulas CHECK (fechas coherentes, estados permitidos) para asegurar la consistencia del expediente médico.

-- SEGURIDAD Y PRIVACIDAD
	-- La separación por esquemas (hospital) e inclusión de vistas controladas (v_enfermeria_pacientes_ingresados) permite aplicar una política de mínimos privilegios (por ejemplo, dar acceso a enfermería solo a la vista sin exponer datos sensibles del paciente).

-- 1.8. Una vez creada la base de datos, realizar al menos dos modificaciones de la estructura utilizando ALTER TABLE. 
-- Modificación 1: Añadir una columna para indicar si la habitación está disponible/mantenimiento
ALTER TABLE Habitacion 
ADD COLUMN estado VARCHAR(20) DEFAULT 'Disponible' NOT NULL;

-- Modificación 2: Añadir una restricción CHECK al estado de la habitación
ALTER TABLE Habitacion 
ADD CONSTRAINT chk_estado_habitacion 
CHECK (estado IN ('Disponible', 'Ocupada', 'Mantenimiento'));

-- EJERCICIO 2: 
ALTER TABLE Paciente ADD COLUMN ciudad VARCHAR(50); 
ALTER TABLE Cita ADD COLUMN duracion INT; --minutos
ALTER TABLE Cita ADD COLUMN diagnostico TEXT; 

-- 2.1. Inserta información suficiente para probar el funcionamiento de la aplicación (míninimo 5 por entidad)
INSERT INTO Especialidad (nombre) VALUES 
('Cardiología'), ('Pediatría'), ('Traumatología'), ('Dermatología'), ('Neurología');

SELECT 
    t.typname AS nombre_dominio,
    e.conname AS nombre_restriccion,
    pg_get_constraintdef(e.oid) AS regla_check
FROM pg_type t
JOIN pg_constraint e ON e.contypid = t.oid
WHERE t.typname = 'email_domain';

-- Eliminar la restricción actual errónea
ALTER DOMAIN email_domain DROP CONSTRAINT email_domain_check;

-- Añadir una regla correcta para emails (que contenga al menos una @)
ALTER DOMAIN email_domain ADD CONSTRAINT email_domain_check CHECK (VALUE ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

-- ProfesionalSanitario (5 registros)
INSERT INTO ProfesionalSanitario (dni, nombre, apellidos, telefono, email, id_especialidad) VALUES 
('11111111A', 'Laura', 'Gómez Perez', '600111222', 'laura.gomez@hospital.es', 1),
('22222222B', 'Carlos', 'Ruiz Martínez', '600222333', 'carlos.ruiz@hospital.es', 2),
('33333333C', 'Marta', 'Sánchez López', '600333444', 'marta.sanchez@hospital.es', 3),
('44444444D', 'David', 'Fernández Gil', '600444555', 'david.fernandez@hospital.es', 4),
('55555555E', 'Elena', 'Torres Vila', '600555666', 'elena.torres@hospital.es', 5);


-- Paciente (5 registros)
INSERT INTO Paciente (dni, nombre, apellidos, fecha_nacimiento, telefono, email, ciudad) VALUES 
('66666666F', 'Juan', 'García Alba', '1985-04-12', '611111111', 'juan.garcia@mail.com', 'Madrid'),
('77777777G', 'Ana', 'Pérez Costa', '1992-08-25', '622222222', 'ana.perez@mail.com', 'Barcelona'),
('88888888H', 'Pedro', 'Roca Bosch', '1978-11-03', '633333333', 'pedro.roca@mail.com', 'Madrid'),
('99999999I', 'Sonia', 'Nadal Soler', '2001-01-15', '644444444', 'sonia.nadal@mail.com', 'Barcelona'),
('00000000J', 'Marc', 'Serra Font', '1995-06-30', '655555555', 'marc.serra@mail.com', 'Girona');

-- HistorialClinio (5 registros)
INSERT INTO HistorialClinico (id_paciente, fecha_apertura, observaciones) VALUES 
(1, '2025-10-10', 'Sin antecedentes graves.'),
(2, '2026-01-15', 'Alergia a la penicilina.'),
(3, '2026-03-01', 'Hipertensión leve.'),
(4, '2026-05-20', 'Control rutinario.'),
(5, '2026-07-01', 'Paciente deportista.');

-- Cita (5 registros)
INSERT INTO Cita (id_paciente, id_profesional, fecha_hora, estado, duracion, diagnostico) VALUES 
(1, 1, '2026-02-10 10:00:00', 'Completada', 30, 'Arritmia leve controlada'),
(2, 2, '2026-03-12 11:30:00', 'Completada', 70, 'Faringitis aguda'),
(3, 1, '2026-04-05 09:15:00', 'Completada', 45, 'Revisión anual favorable'),
(2, 3, '2026-06-18 16:00:00', 'Completada', 65, 'Esguince de tobillo grado 1'),
(1, 1, '2026-07-10 12:00:00', 'Pendiente', 30, NULL);

-- Planta (5 registros)
INSERT INTO Planta (numero_planta, nombre) VALUES 
(1, 'Planta Baja - Urgencias'), (2, 'Planta 1 - Maternidad'), 
(3, 'Planta 2 - Cardiología'), (4, 'Planta 3 - Traumatología'), (5, 'Planta 4 - UCI');

-- Habitación (5 registros)
INSERT INTO Habitacion (numero_habitacion, id_planta, tipo) VALUES 
(101, 1, 'Doble'), (201, 2, 'Individual'), (301, 3, 'Individual'), 
(401, 4, 'Doble'), (501, 5, 'UCI Single');

-- Tratamiento (5 registros)
INSERT INTO Tratamiento (nombre, descipcion, coste) VALUES 
('Paracetamol 1g', 'Analgésico', 5.00),
('Ibuprofeno 600mg', 'Antiinflamatorio', 7.50),
('Amoxicilina', 'Antibiótico', 12.00),
('Reposo absoluto', 'Fisioterapia y descanso', 0.00),
('Monitorización cardíaca', 'Cuidados intensivos', 150.00);

-- Ingresos (5 registros)
INSERT INTO Ingreso (id_historial, id_habitacion, id_tratamiento, fecha_ingreso, fecha_alta) VALUES 
(1, 3, 5, '2026-02-10 12:00:00', '2026-02-15 10:00:00'),
(2, 2, 3, '2026-03-12 13:00:00', '2026-03-14 09:00:00'),
(3, 1, 1, '2026-04-05 10:00:00', '2026-04-06 18:00:00'),
(4, 4, 4, '2026-06-18 18:00:00', NULL), -- Ingreso activo
(5, 5, 5, '2026-07-01 08:00:00', NULL); -- Ingreso activo


-- PREPARACIÓN PREVIA: Creación de columnas necesarias

ALTER TABLE Paciente ADD COLUMN IF NOT EXISTS prioridad VARCHAR(20) DEFAULT 'Normal';
ALTER TABLE Paciente ADD COLUMN IF NOT EXISTS fecha_registro DATE DEFAULT CURRENT_DATE;
ALTER TABLE HistorialClinico ADD COLUMN IF NOT EXISTS fecha_ultima_actualizacion DATE DEFAULT CURRENT_DATE;

-- Para probar 3.1: Cita pendiente con duración < 20 min
INSERT INTO Cita (id_paciente, id_profesional, fecha_hora, estado, duracion) 
VALUES (1, 2, '2026-08-01 10:00:00', 'Pendiente', 15);

-- Para probar 3.2: Cita realizada hace más de 30 días, pendiente (no cancelada)
INSERT INTO Cita (id_paciente, id_profesional, fecha_hora, estado, duracion) 
VALUES (2, 1, '2026-05-01 09:00:00', 'Pendiente', 30);

-- Para probar 3.3: Paciente con MÁS de 5 citas pendientes
INSERT INTO Paciente (dni, nombre, apellidos, fecha_nacimiento, ciudad) 
VALUES ('12345678X', 'Prueba', 'Cinco Citas', '1990-01-01', 'Madrid');

INSERT INTO Cita (id_paciente, id_profesional, fecha_hora, estado, duracion) VALUES
(6, 1, '2026-08-10 10:00:00', 'Pendiente', 30),
(6, 1, '2026-08-11 10:00:00', 'Pendiente', 30),
(6, 1, '2026-08-12 10:00:00', 'Pendiente', 30),
(6, 1, '2026-08-13 10:00:00', 'Pendiente', 30),
(6, 1, '2026-08-14 10:00:00', 'Pendiente', 30),
(6, 1, '2026-08-15 10:00:00', 'Pendiente', 30);

-- Para probar 3.4 y 3.7: Paciente sin citas registrado hace más de 2 años
INSERT INTO Paciente (dni, nombre, apellidos, fecha_nacimiento, fecha_registro) 
VALUES ('55667788W', 'Inactivo', 'Antiguo', '1980-01-01', '2023-01-01');

-- Para probar 3.5: Historial sin paciente registrado en Pacientes, sin citas y > 5 años de antigüedad
INSERT INTO HistorialClinico (id_paciente, fecha_apertura, observaciones, fecha_ultima_actualizacion) 
VALUES (999, '2018-01-01', 'Historial huérfano viejo', '2019-01-01');

-- Para probar 3.6: Cita cancelada cuyo paciente no tiene HistorialClinico
INSERT INTO Paciente (dni, nombre, apellidos, fecha_nacimiento) 
VALUES ('11223344Z', 'Sin', 'Historial', '2000-01-01');

INSERT INTO Cita (id_paciente, id_profesional, fecha_hora, estado, duracion) 
VALUES (8, 1, '2026-01-01 10:00:00', 'Cancelada', 30);



-- 2.2. Consultas: 

-- 2.2.1. Pacientes registrados durante el último año cuya ciudad sea Madrid.
-- WHERE, AND y cálculo de fechas (CURRENT_DATE)
SELECT 
    id_paciente, 
    nombre, 
    apellidos, 
    ciudad, 
    fecha_nacimiento
FROM Paciente
WHERE ciudad = 'Madrid' 
  AND fecha_nacimiento >= CURRENT_DATE - INTERVAL '1 year';

-- 2.2.2. Citas médicas de pacientes de Barcelona o aquellas cuya duración sea superior a 60 min. 
-- JOIN, WHERE, OR 
SELECT 
    c.id_cita, 
    p.nombre AS nombre_paciente, 
    p.ciudad, 
    c.fecha_hora, 
    c.duracion
FROM Cita c
JOIN Paciente p ON c.id_paciente = p.id_paciente
WHERE p.ciudad = 'Barcelona' 
   OR c.duracion > 60;

-- 2.2.3. Identificar los médicos que todavía no tienen asignada ninguna cita médica. 
-- NOT IN
SELECT 
    id_profesional, 
    nombre, 
    apellidos
FROM ProfesionalSanitario
WHERE id_profesional NOT IN (
    SELECT DISTINCT id_profesional 
    FROM Cita 
    WHERE id_profesional IS NOT NULL
);

-- 2.2.4. Obtener un listado con el nombre del paciente, la fecha de la cita, el profesional sanitario que la atendió, la especialidad y el diagnóstico registrado. 
-- JOIN
SELECT 
    p.nombre || ' ' || p.apellidos AS paciente,
    c.fecha_hora AS fecha_cita,
    ps.nombre || ' ' || ps.apellidos AS profesional_sanitario,
    e.nombre AS especialidad,
    c.diagnostico
FROM Cita c
JOIN Paciente p ON c.id_paciente = p.id_paciente
JOIN ProfesionalSanitario ps ON c.id_profesional = ps.id_profesional
JOIN Especialidad e ON ps.id_especialidad = e.id_especialidad;

-- 2.2.5. Mostrar todos los pacientes, incluidos aquellos que todavía no han solicitado ninguna cita médica. 
-- LEFT JOIN
SELECT
	p.id_paciente, 
	p.nombre, 
	p.apellidos, 
	c.id_cita, 
	c.fecha_hora
FROM Paciente p
LEFT JOIN Cita c ON p.id_paciente = c.id_paciente;

-- 2.2.6. Obtener el número total de citas realizadas por cada profesional sanitario y mostrar únicamente aquellos que hayan atendido a más pacientes que la media del resto de profesionales. 
-- CTE (WITH), GROUP BY, HAVING y subconsulta agregación. 
WITH PacientesAtendidosPorMedico AS (
    SELECT 
        id_profesional,
        COUNT(DISTINCT id_paciente) AS total_pacientes,
        COUNT(id_cita) AS total_citas
    FROM Cita
    GROUP BY id_profesional
)
SELECT 
    ps.id_profesional,
    ps.nombre || ' ' || ps.apellidos AS profesional,
    pam.total_citas,
    pam.total_pacientes
FROM PacientesAtendidosPorMedico pam
JOIN ProfesionalSanitario ps ON pam.id_profesional = ps.id_profesional
WHERE pam.total_pacientes > (
    SELECT AVG(total_pacientes) 
    FROM PacientesAtendidosPorMedico
);



-- EJERCICIO 3: 

-- APARTADO A / ACTUALIZACIÓN DE DATOS:  
-- 3.1. Incrementa en un 10% la duración de todas las citas médicas programadas con una duración inferior a 20 min. 
UPDATE Cita
SET duracion = ROUND(duracion * 1.10)
WHERE duracion < 20
  AND estado = 'Pendiente';

-- 3.2. Actualiza el estado de todas las citas médicas realizadas hace más de 30 días a "Completada", siempre que actualmente no estén marcadas como "Cancelda". 
UPDATE Cita
SET estado = 'Completada'
WHERE fecha_hora < CURRENT_DATE - INTERVAL '30 days'
  AND estado <> 'Cancelada';

-- 3.3. Actualiza la prioridad a "Alta" de todos los pacientes que tengan programadas más de cinco citas médicas pendientes.

-- En caso de no tener la columna en Paciente:
ALTER TABLE Paciente ADD COLUMN prioridad VARCHAR(20) DEFAULT 'Normal';

-- Sentencia de actualización:
UPDATE Paciente p
SET prioridad = 'Alta'
WHERE p.id_paciente IN (
    SELECT c.id_paciente
    FROM Cita c
    WHERE c.estado = 'Pendiente'
    GROUP BY c.id_paciente
    HAVING COUNT(c.id_cita) > 5
);


-- 3.4. Actualiza la ciudad de todos los pacientes que todavía no hayan solicitado ninguna cita médica, asignándoles el valor "Sin actividad". 
UPDATE Paciente p
SET ciudad = 'Sin actividad'
WHERE NOT EXISTS (
	SELECT 1
	FROM Cita C
	WHERE c.id_paciente = p.id_paciente
);


-- APARTADO B / ELIMINACIÓN DE DATOS: 
-- 3.5. Elimina todos los hostoriales clínicos que pertenezcan a pacientes que ya no estén registrados en el sistema, no tengan asociada ninguna cita médica, y cuya fecha de última actualización sea anterior a cinco años. 
ALTER TABLE HistorialClinico 
ADD COLUMN fecha_ultima_actualizacion DATE DEFAULT CURRENT_DATE;

-- Sentencia de borrado:
DELETE FROM HistorialClinico hc
WHERE hc.id_paciente NOT IN (SELECT id_paciente FROM Paciente)
  AND NOT EXISTS (
      SELECT 1 
      FROM Cita c 
      WHERE c.id_paciente = hc.id_paciente
  )
  AND hc.fecha_ultima_actualizacion < CURRENT_DATE - INTERVAL '5 years';


-- 3.6. Elimina todas las citas médicas canceladas que no tengan asociado ningún registro en el historial clínico.
DELETE FROM Cita c
WHERE c.estado = 'Cancelada'
	AND NOT EXISTS (
		SELECT 1
		FROM HistorialClinico hc
		WHERE hc.id_paciente = c.id_paciente
	);

-- 3.7. Elimina todos los pacientes que no hayan solicitado ninguna cita médica y que se registraron hace más de dos años. 
ALTER TABLE Paciente
ADD COLUMN fecha_registro DATE DEFAULT CURRENT_DATE;

-- Sentencia de borrado: 
DELETE FROM Paciente p
WHERE p.fecha_registro < CURRENT_DATE - INTERVAL '2 years'
	AND NOT EXISTS (
		SELECT 1
		FROM Cita c
		WHERE c.id_paciente = p.id_paciente
	);

-- 3.8. Ejecuta todas las operaciones anteriores dentro de una transacción: 


-- EJERCICIO 4: FUNCIONES Y TRIGGERS 

-- PARTE A: 
-- Crea una función que determine automáticamente el nivel de prioridad de un paciente aplicando las siguientes reglas: 
-- Más de 10 citas pendietnes -> "ALTA"
-- Entre 5 y 10 -> "MEDIA"
-- Resto -> "BAJA" 


CREATE OR REPLACE FUNCTION obtener_prioridad_paciente(p_id_paciente INT)
RETURNS VARCHAR AS $$
DECLARE
    v_citas_pendientes INT;
    v_prioridad VARCHAR(10);
BEGIN
    -- Contar el número de citas en estado 'Pendiente' del paciente
    SELECT COUNT(*)
    INTO v_citas_pendientes
    FROM Cita
    WHERE id_paciente = p_id_paciente
      AND estado = 'Pendiente';

    -- Aplicar la lógica de negocio indicada
    IF v_citas_pendientes > 10 THEN
        v_prioridad := 'Alta';
    ELSIF v_citas_pendientes BETWEEN 5 AND 10 THEN
        v_prioridad := 'Media';
    ELSE
        v_prioridad := 'Baja';
    END IF;

    RETURN v_prioridad;
END;
$$ LANGUAGE plpgsql;

-- Ejemplo de ejecución: 
SELECT obtener_prioridad_paciente(6) AS prioridad_calculada;


-- PARTE B: 
-- 4.4: Explica qué error lógico contiene el trigger
	-- INCONSISTENCIA DE LA OPERACIÓN (+1 vs -1): 
	-- Al registrar un nuevo ingreso (AFTER INSERT), una habitación pasa a estar ocupada. Por lo tanto, el número de camas disponibles deberís disminuir, no aumentar. 

	-- USO INCORRECTO DE LA VARIABLE ESPECIAL: 
	-- En un trigger de tipo INSERT, la ariable especial que contiene los datos de la nueva fila insertada es NEW, no OLD. 

	-- SINTAXIS DE FUNCIÓN TRIGGER EN POSTGRESQL: 
	-- No se puede escribir la sentencia DML directamente en el cuerpo del CREATE TRIGGER, es obligatorio crear primero una FUNCITON que retorno TRIGGER y asociarla posteriormente mediante el evento. 

-- 4.5: Describe las consecuencias que tendría este error en un rntorno de producción Hospitalario: 
	-- Cada vez que un paciente ingresa, el sistema diría que hay más camas libres de las que realmente hay. 
	-- Un paciente de urgencias o trasladado de quirófano podría ser derivado a una habitación supuestamente disponible que en realidad ya está ocupada. 
	-- La disponibilidad de camas del hospital quedaría totalmente descuadrada y desincronizada respecto los estados reales. 

-- 4.6. Reescribe el trigger para que funcione correctamente. 
-- PASO 1: 
CREATE OR REPLACE FUNCTION fn_actualizar_estado_habitacion()
RETURNS TRIGGER AS $$
BEGIN
    -- Al ingresar un paciente, marcamos la habitación como 'Ocupada'
    -- (o decrementamos camas_disponibles)
    UPDATE Habitacion
    SET estado = 'Ocupada'
    WHERE id_habitacion = NEW.id_habitacion;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- PASO 2: 
CREATE TRIGGER trg_actualizar_estado_habitacion
AFTER INSERT ON Ingreso
FOR EACH ROW
EXECUTE FUNCTION fn_actualizar_estado_habitacion();


-- 4.7. Justifica por qué la solución propuesta corrige el problema y garsntiza el comportamiento esperaod. 
	-- * USO CORRECTO DE NEW: 
	-- Al referencias NEW.id_habitacion, el trigger captura con preciisón la clave primaria de la habitación donde se acaba de registrar el nuevo ingreso. 
	-- * LÓGICA COHERENTE CON EL NEGOCIO: 
	-- Cambiar el estado a "ocupada" refleja fielmente la pérdida de capacidad o de disponibilidad de recepción en esa habitación tras la llegada del paciente. 
	-- * EJECUCIÓN AUTOMATIZADA: 
	-- Al dispararse inmediatamente después del INSERT (AFTER INSERT), se garantiza que el cambio sea instantáneo. 


-- EJERCICIO 5: RAZONAMIENTO TÉCNICO
-- Un compañero propone sustituir todos los JOIN por subconsultas porque "son más fáciles de leer".
-- ¿Estás de acuerdo? Justifica tu respuesta. 

-- No esoty de acuerdo con la propuesta. Sustituir sistemáticamente todos los JOIN por subconsultas es una mala práctica. Aunque las subconsultas pueden resultas conceptualmente más sencillas, desde un punto de vista más técnico perjudican gravemente el rendimiento, la escabilidad y el mantenimiento en entornos reales.
	
	
-- 5.1. Analiza su mantenibilidad. 

	-- OPTIMIZACIÓN EN JOIN: 
	-- Los gestores de bases de datos relacionales (como PostgreSQL) están altamente optimizados para procesar JOIN. 
	-- Utilizan algoritmos eficientes como Hash Join, Marge o Nested Loop mediante índices, tratando los datos en lote (set-based operation).

	-- PROBLEMAS DE LAS SUBCONSULTAS CORRELACIONADAS: 
	-- Las subconsultas en la cláusula SELECT o WHERE a menudo se comportan como subconsultas correlacionadas.
	-- Esto obliga al motor a ejecutar la subconsulta N veces (una por cada fila procesada en la consulta principal), convirtiendo una operación eficiente en un bucle.
	

-- 5.2. Compara su mantenibilidad. 

	-- REDUNDANCIA Y REFACTORIZACIÓN: 
	-- Si se necesitan 5 campos de una tabla relacioada mediante subconsultas, habría que escribir 5 subconsultas casi idénticas en la cláusula SELECT. 
	-- Esto duplica código y dificulta cualquier calbio futuro en la lógica de negocio. 

	-- FRAGILIDAD FRENTE A CAMBIOS: 
	-- Con un JOIN, añadir una nueva columna de la tabla vinculada solo requiere agregar tabla.columna a la proyección, con subconsultas, implica estructurar un nuevo bloque entero.


-- 5.3. Valora la legibilidad del código. 

	-- SINTAXIS DECLARATIVA FRENTE A ANIDAMIENTO: 
	-- Un conjunto de cláusulas JOIN reflejan de manera clara y directa las relaciones del modelo Entidad-Relación. 
	-- (Cita se une a Paciente por id_paciente)

	-- COMPLEJIDAD VISUAL: 
	-- Anidar múltiples subconsultas crea una estructura de "muñeca rusa" que sobrecarga el código y dificulta la comprensión del flujo de datos por parte de otros desarrolladores. 


-- 5.4. Indica situaciones en las que un JOIN resulta más adecuado. 

	-- Cuando necesitamos extraer varios campos de la tabla relacionada (ej. nombre, apellidos, teléfono y email del paciente al consultar una cita).

	-- Cuando se requiere combinar 3 o más tablas para generar reportes analíticos donde el motor de la base de datos debe aplicar índices de forma óptima.

	-- Para combinar registros y utilizar funciones de agregación (SUM, AVG, COUNT) combinadas con GROUP BY.
	

-- 5.5. Indica casos en los que una subconsulta es una mejor opción. 

	-- Comprobación de existencias o no existencias (EXISTS / NOT EXISTS): Para filtrar registros de una tabla sin duplicar filas en la consulta principal (ej. buscar pacientes que no tengan ninguna cita).
	
	-- Comparación contra valores agregados: Cuando necesitamos comparar un campo contra un valor calculado global (ej. WHERE salario > (SELECT AVG(salario) FROM empleados)).
	
	-- Encapsulamiento de datos mediente CTEs(WITH): Para simplificar cálculos intermedios complejos dividiéndolos en pasos modulares antes de hacer el JOIN final.

	






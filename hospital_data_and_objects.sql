-- =============================================
-- SEGUNDA ENTREGA: DATOS + OBJETOS AVANZADOS
-- Base de datos: hospital
-- =============================================

USE hospital;

-- =============================================
-- 1. TABLA DE LOG PARA AUDITORÍA
-- =============================================
CREATE TABLE IF NOT EXISTS log_citas (
    id_log INT AUTO_INCREMENT PRIMARY KEY,
    id_cita INT NOT NULL,
    accion VARCHAR(50) NOT NULL,
    fecha_accion DATETIME DEFAULT CURRENT_TIMESTAMP,
    usuario VARCHAR(50) DEFAULT USER()
) COMMENT='Registro de auditoría de citas';

-- =============================================
-- 2. INSERCIÓN DE DATOS DE PRUEBA
-- =============================================

-- Departamentos
INSERT INTO Departamentos (nombre, descripcion) VALUES
('Cardiología', 'Especialidad en enfermedades del corazón'),
('Pediatría', 'Atención médica a niños y adolescentes'),
('Traumatología', 'Tratamiento de lesiones óseas y musculares');

-- Médicos
INSERT INTO Médicos (nombre, id_departamento, especialidad, email) VALUES
('Dr. Gómez', 1, 'Cardiólogo', 'gomez@hospital.com'),
('Dra. López', 2, 'Pediatra', 'lopez@hospital.com'),
('Dr. Martínez', 3, 'Traumatólogo', 'martinez@hospital.com');

-- Pacientes
INSERT INTO Pacientes (nombre, identificacion, fecha_nacimiento, email, telefono) VALUES
('Juan Pérez', '30123456', '1985-03-15', 'juan@mail.com', '1122334455'),
('María García', '32123456', '1992-07-22', 'maria@mail.com', '1155667788'),
('Carlos Rodríguez', '34123456', '1978-11-30', 'carlos@mail.com', '1199887766');

-- Citas
INSERT INTO Citas (id_paciente, id_medico, fecha, hora, estado) VALUES
(1, 1, '2025-11-05', '09:00:00', 'Programada'),
(2, 2, '2025-11-05', '10:30:00', 'Programada'),
(1, 1, '2025-11-10', '11:00:00', 'Programada'),
(3, 3, '2025-11-06', '14:00:00', 'Programada');

-- Historias Clínicas
INSERT INTO Historias_Clínicas (id_paciente, id_medico, fecha, diagnostico, tratamiento) VALUES
(1, 1, '2025-04-10', 'Hipertensión arterial', 'Losartán 50mg diario'),
(2, 2, '2025-03-20', 'Gripe estacional', 'Reposo y paracetamol'),
(1, 1, '2025-10-15', 'Control de presión', 'Mantener medicación');

-- =============================================
-- 3. VISTAS
-- =============================================

-- Vista 1: Citas activas del día
CREATE OR REPLACE VIEW vista_citas_activas AS
SELECT 
    c.id_cita,
    p.nombre AS paciente,
    m.nombre AS medico,
    c.fecha,
    c.hora,
    c.estado
FROM Citas c
JOIN Pacientes p ON c.id_paciente = p.id_paciente
JOIN Médicos m ON c.id_medico = m.id_medico
WHERE c.estado IN ('Programada', 'En curso')
  AND c.fecha = CURDATE();

-- Vista 2: Pacientes con historia clínica
CREATE OR REPLACE VIEW vista_pacientes_con_historia AS
SELECT DISTINCT p.id_paciente, p.nombre, p.identificacion
FROM Pacientes p
JOIN Historias_Clínicas hc ON p.id_paciente = hc.id_paciente;

-- Vista 3: Carga de trabajo por médico (últimos 30 días)
CREATE OR REPLACE VIEW vista_carga_medicos AS
SELECT 
    m.id_medico,
    m.nombre,
    m.especialidad,
    COUNT(c.id_cita) AS total_citas
FROM Médicos m
LEFT JOIN Citas c ON m.id_medico = c.id_medico 
    AND c.fecha >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY m.id_medico, m.nombre, m.especialidad;

-- =============================================
-- 4. FUNCIONES
-- =============================================

DELIMITER $$

-- Función: calcular edad
CREATE FUNCTION calcular_edad(paciente_id INT)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE edad INT;
    SELECT TIMESTAMPDIFF(YEAR, fecha_nacimiento, CURDATE()) INTO edad
    FROM Pacientes WHERE id_paciente = paciente_id;
    RETURN edad;
END$$

-- Función: obtener estado de cita
CREATE FUNCTION obtener_estado_cita(cita_id INT)
RETURNS VARCHAR(20)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE estado_cita VARCHAR(20);
    SELECT estado INTO estado_cita FROM Citas WHERE id_cita = cita_id;
    RETURN estado_cita;
END$$

DELIMITER ;

-- =============================================
-- 5. STORED PROCEDURES
-- =============================================

DELIMITER $$

-- SP: Registrar nueva cita (verifica disponibilidad)
CREATE PROCEDURE sp_registrar_cita(
    IN paciente_id INT,
    IN medico_id INT,
    IN fecha_cita DATE,
    IN hora_cita TIME
)
BEGIN
    DECLARE conflicto INT DEFAULT 0;
    
    SELECT COUNT(*) INTO conflicto
    FROM Citas
    WHERE id_medico = medico_id
      AND fecha = fecha_cita
      AND hora = hora_cita;
    
    IF conflicto > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El médico ya tiene una cita en ese horario';
    ELSE
        INSERT INTO Citas (id_paciente, id_medico, fecha, hora, estado)
        VALUES (paciente_id, medico_id, fecha_cita, hora_cita, 'Programada');
    END IF;
END$$

-- SP: Actualizar estado de cita
CREATE PROCEDURE sp_actualizar_estado_cita(
    IN cita_id INT,
    IN nuevo_estado VARCHAR(20)
)
BEGIN
    UPDATE Citas SET estado = nuevo_estado WHERE id_cita = cita_id;
END$$

-- SP: Agregar historia clínica
CREATE PROCEDURE sp_agregar_historia(
    IN paciente_id INT,
    IN medico_id INT,
    IN diagnostico TEXT,
    IN tratamiento TEXT
)
BEGIN
    INSERT INTO Historias_Clínicas (id_paciente, id_medico, fecha, diagnostico, tratamiento)
    VALUES (paciente_id, medico_id, CURDATE(), diagnostico, tratamiento);
END$$

DELIMITER ;

-- =============================================
-- 6. TRIGGERS
-- =============================================

DELIMITER $$

-- Trigger: Auditoría al crear cita
CREATE TRIGGER trg_after_insert_cita
AFTER INSERT ON Citas
FOR EACH ROW
BEGIN
    INSERT INTO log_citas (id_cita, accion, fecha_accion)
    VALUES (NEW.id_cita, 'Cita creada', NOW());
END$$

-- Trigger: Proteger eliminación de pacientes con datos
CREATE TRIGGER trg_before_delete_paciente
BEFORE DELETE ON Pacientes
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Citas WHERE id_paciente = OLD.id_paciente)
       OR EXISTS (SELECT 1 FROM Historias_Clínicas WHERE id_paciente = OLD.id_paciente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No se puede eliminar paciente con citas o historias clínicas';
    END IF;
END$$

DELIMITER ;

-- =============================================
-- 7. PRUEBAS RÁPIDAS
-- =============================================

-- Probar función
SELECT calcular_edad(1) AS edad_juan;

-- Probar vista
SELECT * FROM vista_citas_activas;

-- Probar SP
CALL sp_registrar_cita(2, 1, '2025-11-07', '09:00:00');

-- Ver log
SELECT * FROM log_citas;
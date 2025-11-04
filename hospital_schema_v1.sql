-- =============================================
-- PRIMERA ENTREGA: ESQUEMA BASE
-- =============================================

CREATE DATABASE IF NOT EXISTS hospital;
USE hospital;

CREATE TABLE Departamentos (
    id_departamento INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    descripcion TEXT,
    INDEX idx_nombre (nombre)
) COMMENT='Clasifica los departamentos del hospital';

CREATE TABLE Pacientes (
    id_paciente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    identificacion VARCHAR(20) NOT NULL UNIQUE,
    fecha_nacimiento DATE NOT NULL,
    email VARCHAR(50),
    telefono VARCHAR(15)
) COMMENT='Registra datos personales de los pacientes';

CREATE TABLE Médicos (
    id_medico INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    id_departamento INT NOT NULL,
    especialidad VARCHAR(50) NOT NULL,
    email VARCHAR(50),
    FOREIGN KEY (id_departamento) REFERENCES Departamentos(id_departamento)
) COMMENT='Registra datos de los médicos';

CREATE TABLE Citas (
    id_cita INT AUTO_INCREMENT PRIMARY KEY,
    id_paciente INT NOT NULL,
    id_medico INT NOT NULL,
    fecha DATE NOT NULL,
    hora TIME NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'Programada',
    FOREIGN KEY (id_paciente) REFERENCES Pacientes(id_paciente),
    FOREIGN KEY (id_medico) REFERENCES Médicos(id_medico),
    INDEX idx_fecha_hora (fecha, hora)
) COMMENT='Administra las citas médicas';

CREATE TABLE Historias_Clínicas (
    id_historia INT AUTO_INCREMENT PRIMARY KEY,
    id_paciente INT NOT NULL,
    id_medico INT NOT NULL,
    fecha DATE NOT NULL,
    diagnostico TEXT NOT NULL,
    tratamiento TEXT,
    FOREIGN KEY (id_paciente) REFERENCES Pacientes(id_paciente),
    FOREIGN KEY (id_medico) REFERENCES Médicos(id_medico),
    INDEX idx_fecha (fecha)
) COMMENT='Almacena registros médicos';

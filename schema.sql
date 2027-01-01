-- ============================================================
-- ATLAS Gym - Esquema completo, sin datos de clientes
-- Compatible con MySQL 8 y pensado para TiDB Cloud Starter
--
-- Importar en una base NUEVA. No borra ni modifica tablas existentes.
-- Las cuentas de admin y recepción NO van aquí: las crea el servidor al
-- arrancar, con ADMIN_PASSWORD y RECEPCION_PASSWORD.
-- ============================================================
CREATE DATABASE IF NOT EXISTS atlas DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE atlas;

-- 1. Roles (1 = admin, 2 = cliente, 3 = recepción)
CREATE TABLE IF NOT EXISTS roles (
  id_rol INT NOT NULL PRIMARY KEY,
  nombre_rol VARCHAR(50) NOT NULL UNIQUE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO roles (id_rol, nombre_rol) VALUES
  (1, 'administrador'), (2, 'cliente'), (3, 'recepcionista');

-- 2. Usuarios (clientes y personal)
CREATE TABLE IF NOT EXISTS usuarios (
  id_usuario BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre_usuario VARCHAR(200) NULL,
  nombre_completo VARCHAR(150) NOT NULL,
  correo VARCHAR(150) NOT NULL UNIQUE,
  cedula VARCHAR(30) NULL UNIQUE,
  telefono VARCHAR(30) NULL,
  hash_contrasena VARCHAR(255) NULL,
  password_hash VARCHAR(255) NULL,
  id_rol INT NOT NULL DEFAULT 2,
  rol VARCHAR(30) NULL,
  membresia_estado VARCHAR(20) DEFAULT 'activa',
  membresia_vence DATE NULL,
  tiene_deuda TINYINT(1) DEFAULT 0,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Membresías (reconstruida a partir de las consultas de server.js)
CREATE TABLE IF NOT EXISTS membresias (
  id_membresia BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario BIGINT UNSIGNED NOT NULL,
  fecha_inicio DATE NOT NULL,
  fecha_fin DATE NOT NULL,
  estado VARCHAR(20) NOT NULL DEFAULT 'activa',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_membresia_usuario_fin (id_usuario, fecha_fin),
  INDEX idx_membresia_fin (fecha_fin),
  CONSTRAINT fk_membresia_usuario FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Pagos (si se borra el cliente, el pago se conserva)
CREATE TABLE IF NOT EXISTS pagos (
  id_pago INT AUTO_INCREMENT PRIMARY KEY,
  id_usuario BIGINT UNSIGNED NULL,
  nombre_cliente VARCHAR(150) NULL,
  monto DECIMAL(10,2) NOT NULL,
  moneda VARCHAR(20) NOT NULL,
  plan VARCHAR(50) NOT NULL,
  fecha_pago DATE NOT NULL,
  fecha_inicio_plan DATE NULL,
  fecha_fin_plan DATE NULL,
  es_abono TINYINT(1) DEFAULT 0,
  turno ENUM('AM','PM') DEFAULT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_pago_fecha (fecha_pago),
  CONSTRAINT fk_pago_usuario FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE SET NULL
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Asistencias (control de entrada)
CREATE TABLE IF NOT EXISTS asistencias (
  id_asistencia BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario BIGINT UNSIGNED NULL,
  nombre_cliente VARCHAR(150) NULL,
  fecha DATE NOT NULL,
  hora TIME NOT NULL,
  estado_membresia VARCHAR(20) NULL,
  plan VARCHAR(50) NULL,
  tenia_deuda TINYINT(1) DEFAULT 0,
  registrado_por BIGINT UNSIGNED NULL,
  creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_asistencia_fecha (fecha),
  INDEX idx_asistencia_usuario (id_usuario, fecha)
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Rutinas de cada cliente
CREATE TABLE IF NOT EXISTS rutinas (
  id_rutina BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario BIGINT UNSIGNED NOT NULL,
  titulo VARCHAR(150) NOT NULL,
  descripcion TEXT NULL,
  horario VARCHAR(100) NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rutina_usuario FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS ejercicios_rutina (
  id_ejercicio INT AUTO_INCREMENT PRIMARY KEY,
  id_rutina BIGINT UNSIGNED NOT NULL,
  nombre_ejercicio VARCHAR(150) NOT NULL,
  series INT NOT NULL DEFAULT 3,
  repeticiones INT NOT NULL DEFAULT 10,
  peso_kg DECIMAL(6,2) DEFAULT 0.00,
  series_detalle_json TEXT NULL,
  orden INT DEFAULT 1,
  CONSTRAINT fk_ejercicio_rutina FOREIGN KEY (id_rutina) REFERENCES rutinas(id_rutina) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Historial de entrenamientos
CREATE TABLE IF NOT EXISTS historial_sesiones (
  id_sesion INT AUTO_INCREMENT PRIMARY KEY,
  id_usuario BIGINT UNSIGNED NOT NULL,
  id_rutina BIGINT UNSIGNED NOT NULL,
  fecha DATETIME DEFAULT CURRENT_TIMESTAMP,
  detalle_json TEXT NULL,
  CONSTRAINT fk_sesion_usuario FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
  CONSTRAINT fk_sesion_rutina FOREIGN KEY (id_rutina) REFERENCES rutinas(id_rutina) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Plantillas de rutinas
CREATE TABLE IF NOT EXISTS plantillas_rutinas (
  id_plantilla INT AUTO_INCREMENT PRIMARY KEY,
  titulo VARCHAR(150) NOT NULL,
  descripcion TEXT NULL,
  horario VARCHAR(100) NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS ejercicios_plantilla (
  id_ejercicio_plantilla INT AUTO_INCREMENT PRIMARY KEY,
  id_plantilla INT NOT NULL,
  nombre_ejercicio VARCHAR(150) NOT NULL,
  series INT NOT NULL DEFAULT 3,
  repeticiones INT NOT NULL DEFAULT 10,
  peso_kg DECIMAL(6,2) DEFAULT 0.00,
  series_detalle_json TEXT NULL,
  orden INT DEFAULT 1,
  CONSTRAINT fk_ejercicio_plantilla FOREIGN KEY (id_plantilla) REFERENCES plantillas_rutinas(id_plantilla) ON DELETE CASCADE
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Material y contenido adicional
CREATE TABLE IF NOT EXISTS recursos_apoyo (
  id_recurso INT AUTO_INCREMENT PRIMARY KEY,
  titulo VARCHAR(150) NOT NULL,
  descripcion TEXT NULL,
  categoria VARCHAR(50) NOT NULL DEFAULT 'General',
  tipo_recurso ENUM('archivo', 'enlace') NOT NULL DEFAULT 'enlace',
  url_recurso LONGTEXT NOT NULL,
  nombre_archivo_orig VARCHAR(255) NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

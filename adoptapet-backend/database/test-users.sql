-- =====================================================================================================
-- AdoptaPet: usuarios de prueba (user-service, base pets_users) y mascotas de ejemplo (pet-service, al final)
--
-- Ejecútalo después de que user-service haya arrancado al menos una vez, o en una máquina nueva (también crea la tabla):
--   mysql -u root -p < adoptapet-backend/database/test-users.sql
-- Se puede volver a ejecutar: INSERT IGNORE omite los usuarios cuyo usuario, correo o DNI ya existen.
-- Ojo: los omite sin avisar. Si un usuario nuevo no aparece, su usuario, correo o DNI ya está en uso.
--
-- Contraseña de todos los usuarios de abajo: secreto123
--   admin.test   ADMIN    panel completo (trabajadores, usuarios, reportes)
--   worker.test  WORKER   panel del personal (mascotas, solicitudes, entregas)
--   ana.torres*  ADOPTER  sitio público (catálogo, solicitudes)
-- El admin principal del .env (ADMIN_USERNAME) no está aquí: user-service lo crea al arrancar.
--
-- Para agregar un usuario: copia una fila del INSERT y cambia username, email y dni (los tres deben ser únicos).
--   role:     'ADOPTER' | 'WORKER' | 'ADMIN'
--   password: hash BCrypt. Para que la contraseña sea "secreto123" reutiliza este:
--             $2a$10$6iaZlmOqLOUDRvg/7jRNleI1TZ/w4OVUmsDDXpz6Qi/UQVlDnSGem
-- =====================================================================================================

-- El archivo está en UTF-8: sin esto el cliente de MySQL puede leerlo como latin1 y guardar "juguetón" como "juguetÃ³n"
SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS pets_users CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE pets_users;

-- Misma tabla que Hibernate genera a partir de User.java (ddl-auto=update), así el archivo también sirve con la base vacía.
CREATE TABLE IF NOT EXISTS users (
  id         BIGINT       NOT NULL AUTO_INCREMENT,
  active     BIT(1)       NOT NULL,
  address    VARCHAR(250) DEFAULT NULL,
  birth_date DATE         DEFAULT NULL,
  created_at DATETIME(6)  DEFAULT NULL,
  dni        VARCHAR(12)  DEFAULT NULL,   -- número del documento de identidad (DNI, CE o pasaporte)
  document_type VARCHAR(20) DEFAULT NULL, -- DNI | CE | PASSPORT; NULL se interpreta como DNI
  email      VARCHAR(150) NOT NULL,
  firebase_uid VARCHAR(128) DEFAULT NULL,
  first_name VARCHAR(100) DEFAULT NULL,
  last_name  VARCHAR(100) DEFAULT NULL,
  password   VARCHAR(255) NOT NULL,
  phone      VARCHAR(20)  DEFAULT NULL,
  role       ENUM('ADMIN', 'ADOPTER', 'WORKER') NOT NULL,
  updated_at DATETIME(6)  DEFAULT NULL,
  username   VARCHAR(50)  NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY UK6dotkott2kjsp8vw4d0m25fb7 (email),
  UNIQUE KEY UKr43af9ap4edm43mmtq01oddj6 (username),
  UNIQUE KEY UK6aphui3g30h49muho4c91n0yl (dni)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO users
  (username, email, password, role, active, first_name, last_name, dni, birth_date, phone, address, created_at, updated_at)
VALUES
  -- personal
  ('admin.test', 'admin.test@adoptapet.com', '$2a$10$6iaZlmOqLOUDRvg/7jRNleI1TZ/w4OVUmsDDXpz6Qi/UQVlDnSGem', 'ADMIN', b'1', 'Carla', 'Rojas', '71000001', '1988-03-14', '912345678', 'Miraflores, Lima', NOW(6), NOW(6)),
  ('worker.test', 'worker.test@adoptapet.com', '$2a$10$6iaZlmOqLOUDRvg/7jRNleI1TZ/w4OVUmsDDXpz6Qi/UQVlDnSGem', 'WORKER', b'1', 'Luis', 'Paredes', '71000002', '1992-08-21', '923456789', 'Surco, Lima', NOW(6), NOW(6)),
  -- adoptantes
  ('ana.torres512770', 'ana512770@example.com', '$2a$10$6iaZlmOqLOUDRvg/7jRNleI1TZ/w4OVUmsDDXpz6Qi/UQVlDnSGem', 'ADOPTER', b'1', 'Ana', 'Torres', '75127709', '1995-12-05', '987654321', 'Lima, Perú', NOW(6), NOW(6)),
  ('ana.torres577064', 'ana577064@example.com', '$2a$10$12h/fhhHjyncms8dZHLdQeRMLR9jXDPIoWKtgvcnnwm5CaFE4drv.', 'ADOPTER', b'1', 'Ana', 'Torres', '75770649', '1995-12-05', '987654321', 'Lima, Perú', NOW(6), NOW(6)),
  ('ana.torres638717', 'ana638717@example.com', '$2a$10$z8madTEkb9C68fFzFYW45eNkH2MPUN07kcZ5OnRlManzV8PHCphNK', 'ADOPTER', b'1', 'Ana', 'Torres', '76387179', '1995-12-05', '987654321', 'Lima, Perú', NOW(6), NOW(6));

-- Verificar:
-- SELECT id, username, email, role FROM users ORDER BY id;

-- =====================================================================================================
-- Mascotas de ejemplo (pet-service, base pets_catalog). Sus fotos están en database/pet-images/: con Docker el
-- contenedor uploads-seed las copia a uploads/pets; sin Docker cópialas a mano.
-- INSERT IGNORE omite las mascotas cuyo id ya existe.
-- =====================================================================================================

CREATE DATABASE IF NOT EXISTS pets_catalog CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE pets_catalog;

-- Misma tabla que Hibernate genera a partir de Pet.java
CREATE TABLE IF NOT EXISTS pets (
  id                   BIGINT       NOT NULL AUTO_INCREMENT,
  adoption_status      ENUM('ADOPTED', 'AVAILABLE', 'INACTIVE', 'RESERVED') NOT NULL,
  age_months           INT          DEFAULT NULL,
  age_years            INT          DEFAULT NULL,
  breed                VARCHAR(50)  DEFAULT NULL,
  created_at           DATETIME(6)  DEFAULT NULL,
  health_status        ENUM('HEALTHY', 'IN_TREATMENT', 'NOT_FIT') NOT NULL,
  image_name           VARCHAR(255) DEFAULT NULL,
  name                 VARCHAR(50)  NOT NULL,
  observations         VARCHAR(500) DEFAULT NULL,
  sex                  ENUM('FEMALE', 'MALE') NOT NULL,
  species              VARCHAR(30)  NOT NULL,
  sterilization_status ENUM('NOT_STERILIZED', 'STERILIZED', 'UNKNOWN') NOT NULL,
  updated_at           DATETIME(6)  DEFAULT NULL,
  version              BIGINT       DEFAULT NULL,
  deactivation_reason  VARCHAR(500) DEFAULT NULL,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO pets
  (id, name, species, breed, sex, age_years, age_months, health_status, sterilization_status, adoption_status, observations, image_name, version, created_at, updated_at)
VALUES
  (1, 'Luna', 'Perro', 'Mestiza', 'FEMALE', 2, 0, 'HEALTHY', 'STERILIZED', 'AVAILABLE', 'Cariñosa y tranquila. Disfruta los paseos.', '018ce710-9b29-4f25-92d0-9ba08391993b.png', 0, NOW(6), NOW(6)),
  (2, 'Milo', 'Gato', 'Mestizo', 'MALE', 1, 0, 'HEALTHY', 'STERILIZED', 'AVAILABLE', 'Curioso y juguetón. Le encanta dormir al sol.', '15dd6e12-3a20-4484-95f7-2b1d3142a045.png', 0, NOW(6), NOW(6)),
  (3, 'Coco', 'Perro', 'Boyero de Berna', 'MALE', 3, 0, 'HEALTHY', 'NOT_STERILIZED', 'AVAILABLE', 'Noble y protector. Ideal para una casa con patio.', '38a2c800-594d-4be4-8e28-531f8dc1440f.png', 0, NOW(6), NOW(6));

-- Verificar:
-- SELECT id, name, species, adoption_status FROM pets ORDER BY id;

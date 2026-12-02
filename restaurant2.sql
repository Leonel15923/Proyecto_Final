-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Servidor: 127.0.0.1
-- Tiempo de generación: 01-12-2026 a las 08:50:27
-- Versión del servidor: 10.11.16-MariaDB
-- Versión de PHP: 8.5.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de datos: `restaurant2`
--

DELIMITER $$
--
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `Listareservas` ()   BEGIN
  SELECT r.idreserva, r.codigo, r.fechareserva, r.horareserva, r.nombrecliente, r.dnicliente,
         s.nombre AS sede, m.numero AS mesa, m.tipo, r.cantidadpersonas, r.montoadelanto,
         r.metodopago, r.canal, r.estadoreserva
  FROM reserva r
  JOIN mesa m ON m.idmesa = r.idmesa
  JOIN sede s ON s.idsede = m.idsede
  ORDER BY r.fechareserva DESC, r.horareserva;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_estado_mesas` (IN `p_fecha` DATE, IN `p_idsede` INT)   BEGIN
  SELECT m.idmesa, m.numero, m.tipo, m.capacidad,
         CASE
           WHEN m.estadomesa = 'mantenimiento' THEN 'mantenimiento'
           WHEN b.idbloqueo IS NOT NULL        THEN 'bloqueada'
           WHEN r.idreserva IS NOT NULL        THEN 'reservada'
           ELSE 'habilitada'
         END AS estado,
         r.idreserva, r.codigo, r.nombrecliente, r.horareserva
  FROM mesa m
  LEFT JOIN mesa_bloqueo b ON b.idmesa = m.idmesa AND b.fecha = p_fecha
  LEFT JOIN reserva r      ON r.idmesa = m.idmesa AND r.fechareserva = p_fecha AND r.activa = 1
  WHERE m.idsede = p_idsede
  ORDER BY m.numero;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_liberar_no_asistidos` ()   BEGIN
  UPDATE reserva
     SET estadoreserva = 'no_asistio'
   WHERE fechareserva = CURDATE()
     AND estadoreserva = 'confirmada'
     AND ADDTIME(horareserva, '00:15:00') < CURTIME();
  SELECT ROW_COUNT() AS liberadas;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_monitor_reservas` (IN `p_fecha` DATE, IN `p_idsede` INT)   BEGIN
  SELECT r.idreserva, r.codigo, r.nombrecliente, r.dnicliente, m.numero AS mesa,
         r.cantidadpersonas, r.horareserva, r.montoadelanto, r.metodopago,
         r.estadoreserva, r.horallegada, r.canal
  FROM reserva r
  JOIN mesa m ON m.idmesa = r.idmesa
  WHERE r.fechareserva = p_fecha AND m.idsede = p_idsede AND r.estadoreserva <> 'cancelada'
  ORDER BY r.horareserva;
END$$

DELIMITER ;

--

CREATE TABLE `cliente` (
  `idcliente` int(11) NOT NULL,
  `dni` varchar(8) NOT NULL,
  `nombres` varchar(200) NOT NULL,
  `usuario_login` varchar(50) NOT NULL,
  `telefono` varchar(20) NOT NULL,
  `correo` varchar(100) NOT NULL,
  `direccion` varchar(200) DEFAULT NULL,
  `clave` varchar(255) NOT NULL,
  `fechasistema` date NOT NULL,
  `usuario` int(11) DEFAULT NULL,
  `faltasseguidas` tinyint(1) NOT NULL DEFAULT 0,
  `estadocliente` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



INSERT INTO `cliente` (`idcliente`, `dni`, `nombres`, `usuario_login`, `telefono`, `correo`, `direccion`, `clave`, `fechasistema`, `usuario`, `faltasseguidas`, `estadocliente`) VALUES
(1, '71234561', 'Carla Ríos', 'cliente', '987654321', 'cliente@brasayfuego.pe', 'Av. Benavides 1450, Miraflores', '$2y$10$xOeh3M4lK9jK5.fR6arFWee.KYUADB/oou2E9AAYapzp3RUl4PBzK', '2026-11-01', 9, 1, 1),
(2, '72345672', 'Juan Carlos Pérez', 'jperez2026', '987654322', 'juan.perez@gmail.com', 'Av. Antúnez de Mayolo 1020, Los Olivos', '$2y$10$NAhfB1EuZi4KRzV4EG3iju5RvS4QQe6d6uT4eYYq6XW.sKVsa7NIC', '2026-11-02', 9, 1, 1),
(3, '73456783', 'María Rodríguez Silva', 'mrodriguez', '987654323', 'maria.rod@hotmail.com', 'Av. José Larco 850, Miraflores', '$2y$10$PfPnhtUO41NfVfJ6lDM/3uvDotuXCTqaGk6DRLGx1NYJDZLEn4Xuq', '2026-11-03', 9, 2, 1),
(4, '74567894', 'Carlos Mendoza Castro', 'cmendoza', '987654324', 'carlos.mendoza@gmail.com', 'Av. Caminos del Inca 1240, Surco', '$2y$10$LxJ9QgdyHJGGH4VKOhwRJOIIdRnjZNdEb5fViAfMzDvX4oKLiUFSi', '2026-11-04', 9, 0, 1),
(5, '74567897', 'Carlos Mendoza', 'mendez12', '987654356', 'carlos@gmail.com', 'su casa', '$2y$12$TroZ5zJ5DQ.FPGkleV1ro./r65XNND6hJE6V.9jscTfB1jYqjFunO', '2026-12-01', 9, 0, 1);


DELIMITER $$
CREATE TRIGGER `trg_cliente_reactivar` BEFORE UPDATE ON `cliente` FOR EACH ROW BEGIN
  IF OLD.estadocliente = 0 AND NEW.estadocliente = 1 THEN
    SET NEW.faltasseguidas = 0;
  END IF;
END
$$
DELIMITER ;



CREATE TABLE `configuracion` (
  `clave` varchar(50) NOT NULL,
  `valor` varchar(255) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



INSERT INTO `configuracion` (`clave`, `valor`) VALUES
('reservas_web_abiertas', '1');


CREATE TABLE `mesa` (
  `idmesa` int(11) NOT NULL,
  `idsede` int(11) NOT NULL,
  `numero` int(3) NOT NULL,
  `tipo` enum('normal','familiar') NOT NULL DEFAULT 'normal',
  `capacidad` int(2) NOT NULL,
  `estadomesa` enum('activa','mantenimiento') NOT NULL DEFAULT 'activa'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `mesa` (`idmesa`, `idsede`, `numero`, `tipo`, `capacidad`, `estadomesa`) VALUES
(1, 1, 1, 'normal', 4, 'activa'),
(2, 1, 2, 'normal', 4, 'activa'),
(3, 1, 3, 'normal', 4, 'activa'),
(4, 1, 4, 'normal', 4, 'activa'),
(5, 1, 5, 'familiar', 8, 'activa'),
(6, 1, 6, 'familiar', 8, 'mantenimiento'),
(7, 2, 1, 'normal', 4, 'activa'),
(8, 2, 2, 'normal', 4, 'activa'),
(9, 2, 3, 'normal', 4, 'activa'),
(10, 2, 4, 'normal', 4, 'activa'),
(11, 2, 5, 'familiar', 8, 'activa'),
(12, 2, 6, 'familiar', 8, 'activa'),
(13, 3, 1, 'normal', 4, 'activa'),
(14, 3, 2, 'normal', 4, 'activa'),
(15, 3, 3, 'normal', 4, 'activa'),
(16, 3, 4, 'normal', 4, 'activa'),
(17, 3, 5, 'familiar', 8, 'activa'),
(18, 3, 6, 'familiar', 8, 'activa'),
(19, 1, 7, 'normal', 4, 'activa');


CREATE TABLE `mesa_bloqueo` (
  `idbloqueo` int(11) NOT NULL,
  `idmesa` int(11) NOT NULL,
  `fecha` date NOT NULL,
  `motivo` varchar(150) DEFAULT NULL,
  `idtrabajador` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `mesa_bloqueo` (`idbloqueo`, `idmesa`, `fecha`, `motivo`, `idtrabajador`) VALUES
(1, 4, '2026-11-30', 'Evento privado en zona ventana', 9),
(3, 8, '2026-12-02', 'Reparación de sillas', 9),
(4, 17, '2026-12-05', 'Reservada para evento de la empresa', 9),
(5, 12, '2026-11-27', 'Fumigación del salón', 9),
(6, 1, '2026-12-13', NULL, 9),
(7, 2, '2026-12-13', NULL, 9),
(8, 3, '2026-12-13', NULL, 9),
(9, 5, '2026-12-13', NULL, 9),
(10, 4, '2026-12-13', NULL, 9),
(11, 19, '2026-12-13', NULL, 9),
(12, 3, '2026-12-01', NULL, 9);


CREATE TABLE `platos` (
  `idplato` int(11) NOT NULL,
  `nombreplato` varchar(100) NOT NULL,
  `descripcion` varchar(255) DEFAULT NULL,
  `categoria` varchar(100) NOT NULL,
  `precio` decimal(10,2) NOT NULL DEFAULT 0.00,
  `precio_anterior` decimal(10,2) DEFAULT NULL,
  `imagen` varchar(150) DEFAULT 'pollo_entero.png',
  `estadoplato` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `platos` (`idplato`, `nombreplato`, `descripcion`, `categoria`, `precio`, `precio_anterior`, `imagen`, `estadoplato`) VALUES
(1, 'Combo Banquete Fuego Familiar', '1 Pollo Entero + Papas Familiares + Ensalada + Chicha 1.5L + 6 Tequeños de regalo', 'Promos Destacadas', 72.90, 89.90, 'combo_banquete_familiar.jpg', 1),
(2, 'Dúo Brasa Personal (2 Pers.)', '1/2 Pollo a la Brasa + Papas + Ensalada + 2 Chichas de 500ml', 'Piqueos & Entradas', 42.90, 52.90, 'duo_brasa_personal.jpg', 0),
(3, 'Mega Banquete 1 y 1/2 Pollo', '1 Pollo y Medio + Papas Gigantes + Ensalada + Chicha 1.5L', 'Promos Destacadas', 94.90, 110.00, 'mega_banquete.png', 1),
(4, 'Dúo Mostrito Callejero (2x1)', '2 Mostritos con arroz chaufa + 1/4 pollo c/u + 2 Chichas', 'Promos Destacadas', 46.90, 54.90, 'duo_mostrito.jpg', 1),
(5, 'Súper Salchi Combo + Tequeños', 'Salchipapa especial con trozos de pollo + 4 Tequeños + 2 Gaseosas', 'Promos Destacadas', 24.90, 29.90, 'super_salchi_combo.jpg', 1),
(6, '1 Pollo Entero + Papas', 'Con papas familiares, ensalada grande y cremas de la casa', 'Pollos a la Brasa', 68.90, NULL, 'pollo_entero.png', 1),
(7, '1/2 Pollo + Papas', 'Papas medianas, ensalada y cremas de la casa', 'Pollos a la Brasa', 38.90, NULL, 'medio_pollo.png', 1),
(8, '1/4 de Pollo Personal', 'Presa a elección + papas fritas y ensalada fresca', 'Pollos a la Brasa', 22.90, NULL, 'cuarto_pollo.png', 1),
(9, '1/8 de Pollo Junior', 'Porción ideal para niños con papas fritas', 'Pollos a la Brasa', 14.90, NULL, 'octavo_pollo.png', 1),
(10, 'Mostrito Clásico', '1/4 de pollo a la brasa + arroz chaufa + papas fritas', 'Mostritos & Chaufa', 24.90, NULL, 'mostrito.png', 1),
(11, 'Arroz Chaufa de Pollo', 'Clásico arroz chaufa salteado al wok con trozos de pollo', 'Mostritos & Chaufa', 21.90, NULL, 'chaufa_pollo.png', 1),
(12, 'Tequeños de Queso (6 und.)', 'Crujientes tequeños rellenos de queso con salsa guacamole', 'Piqueos & Entradas', 14.90, NULL, 'tequenos.png', 1),
(13, 'Salchipapa Clásica', 'Papas nativas crocantes con hot dog frankfurter y cremas', 'Piqueos & Entradas', 16.90, NULL, 'salchipapa.jpg', 1),
(14, 'Chicha Morada 1L', 'Chicha morada artesanal preparada con maíz morado y fruta', 'Bebidas & Chicha', 12.90, NULL, 'chicha_morada.png', 0),
(15, 'Gaseosa 1.5L', 'Inca Kola o Coca-Cola helada de 1.5 litros', 'Bebidas & Chicha', 11.90, NULL, 'gaseosa.png', 1),
(16, 'Mazamorra y Arroz con Leche', 'Clásico combinado peruano con canela en polvo', 'Postres', 9.90, NULL, 'mazamorra_arroz_leche.png', 1);


CREATE TABLE `reserva` (
  `idreserva` int(11) NOT NULL,
  `codigo` varchar(12) NOT NULL,
  `idcliente` int(11) DEFAULT NULL,
  `nombrecliente` varchar(200) NOT NULL,
  `dnicliente` varchar(8) NOT NULL,
  `idmesa` int(11) NOT NULL,
  `fechareserva` date NOT NULL,
  `horareserva` time NOT NULL,
  `cantidadpersonas` int(2) NOT NULL,
  `montoadelanto` decimal(10,2) NOT NULL,
  `metodopago` varchar(30) NOT NULL,
  `canal` enum('web','telefono') NOT NULL DEFAULT 'web',
  `estadoreserva` enum('confirmada','asistio','no_asistio','cancelada') NOT NULL DEFAULT 'confirmada',
  `horallegada` time DEFAULT NULL,
  `idtrabajador` int(11) DEFAULT NULL,
  `fecharegistro` datetime NOT NULL DEFAULT current_timestamp(),
  `activa` tinyint(1) GENERATED ALWAYS AS (if(`estadoreserva` in ('confirmada','asistio'),1,NULL)) STORED
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `reserva` (`idreserva`, `codigo`, `idcliente`, `nombrecliente`, `dnicliente`, `idmesa`, `fechareserva`, `horareserva`, `cantidadpersonas`, `montoadelanto`, `metodopago`, `canal`, `estadoreserva`, `horallegada`, `idtrabajador`, `fecharegistro`) VALUES
(1, 'RES-00001', NULL, 'Ricardo Mendoza', '75786882', 1, '2026-11-16', '21:00:00', 3, 40.00, 'Plin', 'telefono', 'asistio', '21:08:00', 1, '2026-11-12 22:40:00'),
(2, 'RES-00002', NULL, 'Luis Torres', '74617421', 6, '2026-11-16', '21:00:00', 6, 60.00, 'Plin', 'telefono', 'no_asistio', NULL, 1, '2026-11-15 12:15:00'),
(3, 'RES-00003', NULL, 'Diego Chávez', '58534300', 7, '2026-11-16', '19:00:00', 4, 50.00, 'Plin', 'telefono', 'asistio', '19:04:00', 2, '2026-11-12 12:00:00'),
(4, 'RES-00004', 1, 'Carla Ríos', '71234561', 8, '2026-11-16', '13:30:00', 2, 25.00, 'Plin', 'web', 'asistio', '13:33:00', 2, '2026-11-10 16:06:00'),
(5, 'RES-00005', 1, 'Carla Ríos', '71234561', 11, '2026-11-16', '19:00:00', 6, 60.00, 'Yape', 'web', 'asistio', '19:05:00', 2, '2026-11-12 15:39:00'),
(6, 'RES-00006', NULL, 'Ana Lucía Paredes', '52560774', 13, '2026-11-16', '19:30:00', 2, 25.00, 'Yape', 'telefono', 'no_asistio', NULL, 9, '2026-11-14 21:20:00'),
(7, 'RES-00007', 1, 'Carla Ríos', '71234561', 14, '2026-11-16', '20:30:00', 1, 15.00, 'Tarjeta', 'web', 'asistio', '20:30:00', 9, '2026-11-14 10:02:00'),
(8, 'RES-00008', 2, 'Juan Carlos Pérez', '72345672', 1, '2026-11-17', '20:30:00', 1, 15.00, 'Plin', 'web', 'asistio', '20:34:00', 1, '2026-11-15 12:30:00'),
(9, 'RES-00009', NULL, 'Pedro Salinas', '53871898', 4, '2026-11-17', '21:00:00', 2, 25.00, 'Yape', 'telefono', 'no_asistio', NULL, 1, '2026-11-16 19:24:00'),
(10, 'RES-00010', NULL, 'Fernando Rojas', '51009484', 5, '2026-11-17', '12:00:00', 6, 60.00, 'Yape', 'telefono', 'asistio', '12:08:00', 1, '2026-11-13 21:00:00'),
(11, 'RES-00011', 2, 'Juan Carlos Pérez', '72345672', 7, '2026-11-17', '19:00:00', 4, 50.00, 'Yape', 'web', 'asistio', '18:57:00', 2, '2026-11-13 15:16:00'),
(12, 'RES-00012', 1, 'Carla Ríos', '71234561', 9, '2026-11-17', '21:00:00', 4, 50.00, 'Plin', 'web', 'asistio', '20:56:00', 2, '2026-11-12 18:47:00'),
(13, 'RES-00013', 1, 'Carla Ríos', '71234561', 10, '2026-11-17', '13:30:00', 4, 50.00, 'Yape', 'web', 'asistio', '13:32:00', 2, '2026-11-14 11:54:00'),
(14, 'RES-00014', NULL, 'Fernando Rojas', '51009484', 12, '2026-11-17', '19:00:00', 5, 60.00, 'Plin', 'telefono', 'no_asistio', NULL, 2, '2026-11-15 19:43:00'),
(15, 'RES-00015', 3, 'María Rodríguez Silva', '73456783', 13, '2026-11-17', '19:00:00', 2, 25.00, 'Plin', 'web', 'asistio', '19:07:00', 9, '2026-11-15 15:47:00'),
(16, 'RES-00016', NULL, 'Carmen Vega', '55491917', 18, '2026-11-17', '19:00:00', 6, 60.00, 'Plin', 'telefono', 'asistio', '19:03:00', 9, '2026-11-15 09:18:00'),
(17, 'RES-00017', 2, 'Juan Carlos Pérez', '72345672', 2, '2026-11-18', '13:30:00', 4, 50.00, 'Tarjeta', 'web', 'cancelada', NULL, NULL, '2026-11-14 19:53:00'),
(18, 'RES-00018', 3, 'María Rodríguez Silva', '73456783', 6, '2026-11-18', '19:30:00', 8, 100.00, 'Yape', 'web', 'asistio', '19:36:00', 1, '2026-11-16 16:16:00'),
(19, 'RES-00019', NULL, 'Diego Chávez', '58534300', 8, '2026-11-18', '21:00:00', 3, 40.00, 'Plin', 'telefono', 'asistio', '21:13:00', 2, '2026-11-17 20:55:00'),
(20, 'RES-00020', 3, 'María Rodríguez Silva', '73456783', 11, '2026-11-18', '19:00:00', 6, 60.00, 'Yape', 'web', 'asistio', '19:00:00', 2, '2026-11-14 09:36:00'),
(21, 'RES-00021', 4, 'Carlos Mendoza Castro', '74567894', 14, '2026-11-18', '21:00:00', 2, 25.00, 'Yape', 'web', 'asistio', '21:13:00', 9, '2026-11-14 14:02:00'),
(22, 'RES-00022', 4, 'Carlos Mendoza Castro', '74567894', 15, '2026-11-18', '12:00:00', 4, 50.00, 'Yape', 'web', 'asistio', '11:56:00', 9, '2026-11-16 20:51:00'),
(23, 'RES-00023', 2, 'Juan Carlos Pérez', '72345672', 16, '2026-11-18', '19:00:00', 3, 40.00, 'Yape', 'web', 'asistio', '19:00:00', 9, '2026-11-16 16:00:00'),
(24, 'RES-00024', 4, 'Carlos Mendoza Castro', '74567894', 17, '2026-11-18', '20:30:00', 5, 60.00, 'Tarjeta', 'web', 'asistio', '20:38:00', 9, '2026-11-15 10:33:00'),
(25, 'RES-00025', 3, 'María Rodríguez Silva', '73456783', 18, '2026-11-18', '12:00:00', 6, 60.00, 'Tarjeta', 'web', 'asistio', '11:55:00', 9, '2026-11-16 11:12:00'),
(26, 'RES-00026', NULL, 'Ricardo Mendoza', '75786882', 2, '2026-11-19', '19:30:00', 1, 15.00, 'Plin', 'telefono', 'asistio', '19:38:00', 1, '2026-11-14 19:38:00'),
(27, 'RES-00027', NULL, 'Fernando Rojas', '51009484', 4, '2026-11-19', '13:00:00', 3, 40.00, 'Plin', 'telefono', 'cancelada', NULL, 1, '2026-11-14 09:42:00'),
(28, 'RES-00028', 1, 'Carla Ríos', '71234561', 5, '2026-11-19', '21:00:00', 8, 100.00, 'Plin', 'web', 'asistio', '21:13:00', 1, '2026-11-17 14:14:00'),
(29, 'RES-00029', NULL, 'Gabriela Flores', '70856133', 6, '2026-11-19', '21:00:00', 6, 60.00, 'Plin', 'telefono', 'asistio', '20:55:00', 1, '2026-11-13 13:29:00'),
(30, 'RES-00030', 4, 'Carlos Mendoza Castro', '74567894', 7, '2026-11-19', '13:00:00', 4, 50.00, 'Tarjeta', 'web', 'asistio', '12:58:00', 2, '2026-11-18 13:46:00'),
(31, 'RES-00031', NULL, 'Carmen Vega', '55491917', 8, '2026-11-19', '21:00:00', 3, 40.00, 'Yape', 'telefono', 'asistio', '20:58:00', 2, '2026-11-17 19:04:00'),
(32, 'RES-00032', 1, 'Carla Ríos', '71234561', 12, '2026-11-19', '20:30:00', 6, 60.00, 'Tarjeta', 'web', 'cancelada', NULL, NULL, '2026-11-18 17:19:00'),
(33, 'RES-00033', NULL, 'Andrés Quispe', '41497087', 14, '2026-11-19', '12:00:00', 1, 15.00, 'Yape', 'telefono', 'asistio', '11:56:00', 9, '2026-11-16 13:55:00'),
(34, 'RES-00034', NULL, 'Ricardo Mendoza', '75786882', 16, '2026-11-19', '20:30:00', 3, 40.00, 'Plin', 'telefono', 'no_asistio', NULL, 9, '2026-11-16 12:54:00'),
(35, 'RES-00035', NULL, 'Carmen Vega', '55491917', 17, '2026-11-19', '20:00:00', 8, 100.00, 'Yape', 'telefono', 'asistio', '19:55:00', 9, '2026-11-18 22:52:00'),
(36, 'RES-00036', 1, 'Carla Ríos', '71234561', 2, '2026-11-20', '20:30:00', 4, 50.00, 'Plin', 'web', 'asistio', '20:30:00', 1, '2026-11-19 18:31:00'),
(37, 'RES-00037', 1, 'Carla Ríos', '71234561', 3, '2026-11-20', '19:30:00', 2, 25.00, 'Yape', 'web', 'cancelada', NULL, NULL, '2026-11-15 14:07:00'),
(38, 'RES-00038', 4, 'Carlos Mendoza Castro', '74567894', 4, '2026-11-20', '21:00:00', 2, 25.00, 'Tarjeta', 'web', 'asistio', '20:57:00', 1, '2026-11-17 15:44:00'),
(39, 'RES-00039', 1, 'Carla Ríos', '71234561', 5, '2026-11-20', '19:30:00', 7, 100.00, 'Plin', 'web', 'asistio', '19:26:00', 1, '2026-11-19 09:07:00'),
(40, 'RES-00040', NULL, 'Ricardo Mendoza', '75786882', 6, '2026-11-20', '13:30:00', 6, 60.00, 'Yape', 'telefono', 'asistio', '13:37:00', 1, '2026-11-14 22:45:00'),
(41, 'RES-00041', 1, 'Carla Ríos', '71234561', 9, '2026-11-20', '13:30:00', 1, 15.00, 'Plin', 'web', 'asistio', '13:41:00', 2, '2026-11-16 14:13:00'),
(42, 'RES-00042', 2, 'Juan Carlos Pérez', '72345672', 12, '2026-11-20', '13:30:00', 6, 60.00, 'Tarjeta', 'web', 'asistio', '13:44:00', 2, '2026-11-16 20:51:00'),
(43, 'RES-00043', 2, 'Juan Carlos Pérez', '72345672', 13, '2026-11-20', '12:00:00', 3, 40.00, 'Tarjeta', 'web', 'asistio', '12:10:00', 9, '2026-11-19 10:01:00'),
(44, 'RES-00044', NULL, 'Valeria Núñez', '44665779', 15, '2026-11-20', '12:00:00', 1, 15.00, 'Yape', 'telefono', 'asistio', '12:05:00', 9, '2026-11-16 13:47:00'),
(45, 'RES-00045', NULL, 'Miguel Ángel Ríos', '61818397', 16, '2026-11-20', '21:00:00', 4, 50.00, 'Plin', 'telefono', 'asistio', '21:03:00', 9, '2026-11-16 17:30:00'),
(46, 'RES-00046', 1, 'Carla Ríos', '71234561', 2, '2026-11-21', '13:00:00', 4, 50.00, 'Plin', 'web', 'cancelada', NULL, NULL, '2026-11-19 15:55:00'),
(47, 'RES-00047', 2, 'Juan Carlos Pérez', '72345672', 5, '2026-11-21', '20:00:00', 7, 100.00, 'Yape', 'web', 'asistio', '20:08:00', 1, '2026-11-20 21:14:00'),
(48, 'RES-00048', 3, 'María Rodríguez Silva', '73456783', 7, '2026-11-21', '20:00:00', 3, 40.00, 'Plin', 'web', 'asistio', '20:01:00', 2, '2026-11-18 09:09:00'),
(49, 'RES-00049', 2, 'Juan Carlos Pérez', '72345672', 9, '2026-11-21', '20:30:00', 2, 25.00, 'Yape', 'web', 'asistio', '20:27:00', 2, '2026-11-20 19:47:00'),
(50, 'RES-00050', NULL, 'Andrés Quispe', '41497087', 10, '2026-11-21', '21:00:00', 1, 15.00, 'Plin', 'telefono', 'asistio', '21:01:00', 2, '2026-11-19 17:22:00'),
(51, 'RES-00051', NULL, 'Diego Chávez', '58534300', 14, '2026-11-21', '13:30:00', 2, 25.00, 'Yape', 'telefono', 'asistio', '13:30:00', 9, '2026-11-16 13:51:00'),
(52, 'RES-00052', 2, 'Juan Carlos Pérez', '72345672', 16, '2026-11-21', '14:00:00', 1, 15.00, 'Yape', 'web', 'asistio', '14:11:00', 9, '2026-11-15 19:34:00'),
(53, 'RES-00053', 4, 'Carlos Mendoza Castro', '74567894', 17, '2026-11-21', '21:00:00', 6, 60.00, 'Tarjeta', 'web', 'asistio', '21:03:00', 9, '2026-11-20 11:18:00'),
(54, 'RES-00054', 2, 'Juan Carlos Pérez', '72345672', 5, '2026-11-22', '21:00:00', 6, 60.00, 'Plin', 'web', 'asistio', '21:08:00', 1, '2026-11-21 11:31:00'),
(55, 'RES-00055', 3, 'María Rodríguez Silva', '73456783', 9, '2026-11-22', '13:30:00', 3, 40.00, 'Tarjeta', 'web', 'asistio', '13:26:00', 2, '2026-11-17 17:29:00'),
(56, 'RES-00056', NULL, 'Andrés Quispe', '41497087', 10, '2026-11-22', '20:00:00', 3, 40.00, 'Plin', 'telefono', 'no_asistio', NULL, 2, '2026-11-19 19:29:00'),
(57, 'RES-00057', 1, 'Carla Ríos', '71234561', 13, '2026-11-22', '21:00:00', 4, 50.00, 'Plin', 'web', 'asistio', '21:08:00', 9, '2026-11-21 17:23:00'),
(58, 'RES-00058', NULL, 'Andrés Quispe', '41497087', 16, '2026-11-22', '12:00:00', 3, 40.00, 'Yape', 'telefono', 'asistio', '12:02:00', 9, '2026-11-16 19:26:00'),
(59, 'RES-00059', 2, 'Juan Carlos Pérez', '72345672', 6, '2026-11-23', '14:00:00', 7, 100.00, 'Yape', 'web', 'asistio', '14:10:00', 1, '2026-11-18 09:40:00'),
(60, 'RES-00060', NULL, 'Diego Chávez', '58534300', 14, '2026-11-23', '13:30:00', 4, 50.00, 'Yape', 'telefono', 'no_asistio', NULL, 9, '2026-11-22 11:31:00'),
(61, 'RES-00061', NULL, 'Rosa Huamán', '48273336', 17, '2026-11-23', '13:00:00', 6, 60.00, 'Plin', 'telefono', 'no_asistio', NULL, 9, '2026-11-22 10:42:00'),
(62, 'RES-00062', 1, 'Carla Ríos', '71234561', 18, '2026-11-23', '12:00:00', 7, 100.00, 'Plin', 'web', 'asistio', '12:05:00', 9, '2026-11-19 09:05:00'),
(63, 'RES-00063', NULL, 'Miguel Ángel Ríos', '61818397', 1, '2026-11-24', '19:00:00', 2, 25.00, 'Yape', 'telefono', 'no_asistio', NULL, 1, '2026-11-19 20:07:00'),
(64, 'RES-00064', 1, 'Carla Ríos', '71234561', 2, '2026-11-24', '19:00:00', 4, 50.00, 'Tarjeta', 'web', 'asistio', '19:01:00', 1, '2026-11-21 09:55:00'),
(65, 'RES-00065', 2, 'Juan Carlos Pérez', '72345672', 4, '2026-11-24', '12:00:00', 2, 25.00, 'Plin', 'web', 'asistio', '11:56:00', 1, '2026-11-18 09:23:00'),
(66, 'RES-00066', NULL, 'Carmen Vega', '55491917', 5, '2026-11-24', '12:00:00', 6, 60.00, 'Yape', 'telefono', 'asistio', '11:56:00', 1, '2026-11-19 17:45:00'),
(67, 'RES-00067', NULL, 'Diego Chávez', '58534300', 7, '2026-11-24', '13:30:00', 3, 40.00, 'Plin', 'telefono', 'asistio', '13:27:00', 2, '2026-11-22 15:58:00'),
(68, 'RES-00068', 1, 'Carla Ríos', '71234561', 13, '2026-11-24', '19:00:00', 3, 40.00, 'Plin', 'web', 'asistio', '18:57:00', 9, '2026-11-23 10:48:00'),
(69, 'RES-00069', NULL, 'Patricia León', '79745564', 15, '2026-11-24', '12:00:00', 4, 50.00, 'Plin', 'telefono', 'asistio', '12:14:00', 9, '2026-11-22 20:10:00'),
(70, 'RES-00070', NULL, 'Miguel Ángel Ríos', '61818397', 16, '2026-11-24', '21:00:00', 2, 25.00, 'Plin', 'telefono', 'asistio', '21:09:00', 9, '2026-11-18 21:32:00'),
(71, 'RES-00071', 4, 'Carlos Mendoza Castro', '74567894', 3, '2026-11-25', '20:00:00', 3, 40.00, 'Yape', 'web', 'asistio', '20:14:00', 1, '2026-11-20 13:10:00'),
(72, 'RES-00072', 3, 'María Rodríguez Silva', '73456783', 6, '2026-11-25', '19:30:00', 5, 60.00, 'Tarjeta', 'web', 'cancelada', NULL, NULL, '2026-11-19 13:31:00'),
(73, 'RES-00073', NULL, 'Andrés Quispe', '41497087', 9, '2026-11-25', '20:00:00', 3, 40.00, 'Yape', 'telefono', 'asistio', '20:12:00', 2, '2026-11-21 18:50:00'),
(74, 'RES-00074', NULL, 'Luis Torres', '74617421', 11, '2026-11-25', '21:00:00', 8, 100.00, 'Yape', 'telefono', 'asistio', '21:10:00', 2, '2026-11-23 20:22:00'),
(75, 'RES-00075', NULL, 'Valeria Núñez', '44665779', 13, '2026-11-25', '20:30:00', 2, 25.00, 'Yape', 'telefono', 'asistio', '20:39:00', 9, '2026-11-20 09:38:00'),
(76, 'RES-00076', NULL, 'Miguel Ángel Ríos', '61818397', 14, '2026-11-25', '19:30:00', 4, 50.00, 'Yape', 'telefono', 'asistio', '19:37:00', 9, '2026-11-19 17:44:00'),
(77, 'RES-00077', 4, 'Carlos Mendoza Castro', '74567894', 15, '2026-11-25', '19:00:00', 2, 25.00, 'Tarjeta', 'web', 'cancelada', NULL, NULL, '2026-11-19 10:51:00'),
(78, 'RES-00078', 3, 'María Rodríguez Silva', '73456783', 18, '2026-11-25', '20:00:00', 8, 100.00, 'Tarjeta', 'web', 'asistio', '20:14:00', 9, '2026-11-23 12:37:00'),
(79, 'RES-00079', NULL, 'Carmen Vega', '55491917', 1, '2026-11-26', '19:30:00', 3, 40.00, 'Yape', 'telefono', 'asistio', '19:35:00', 1, '2026-11-25 09:13:00'),
(80, 'RES-00080', 4, 'Carlos Mendoza Castro', '74567894', 4, '2026-11-26', '20:00:00', 3, 40.00, 'Yape', 'web', 'asistio', '20:00:00', 1, '2026-11-20 16:04:00'),
(81, 'RES-00081', NULL, 'Diego Chávez', '58534300', 5, '2026-11-26', '14:00:00', 5, 60.00, 'Plin', 'telefono', 'no_asistio', NULL, 1, '2026-11-25 10:22:00'),
(82, 'RES-00082', NULL, 'Gabriela Flores', '70856133', 6, '2026-11-26', '20:00:00', 5, 60.00, 'Plin', 'telefono', 'asistio', '20:10:00', 1, '2026-11-21 22:22:00'),
(83, 'RES-00083', NULL, 'Fernando Rojas', '51009484', 9, '2026-11-26', '21:00:00', 4, 50.00, 'Plin', 'telefono', 'asistio', '21:08:00', 2, '2026-11-23 15:24:00'),
(84, 'RES-00084', NULL, 'Ricardo Mendoza', '75786882', 15, '2026-11-26', '20:30:00', 3, 40.00, 'Plin', 'telefono', 'asistio', '20:27:00', 9, '2026-11-23 21:49:00'),
(85, 'RES-00085', 3, 'María Rodríguez Silva', '73456783', 16, '2026-11-26', '14:00:00', 2, 25.00, 'Plin', 'web', 'asistio', '14:02:00', 9, '2026-11-22 12:50:00'),
(86, 'RES-00086', NULL, 'Gabriela Flores', '70856133', 18, '2026-11-26', '21:00:00', 8, 100.00, 'Plin', 'telefono', 'asistio', '20:59:00', 9, '2026-11-23 20:24:00'),
(87, 'RES-00087', 1, 'Carla Ríos', '71234561', 2, '2026-11-27', '20:00:00', 2, 25.00, 'Yape', 'web', 'asistio', '19:59:00', 1, '2026-11-21 20:00:00'),
(88, 'RES-00088', 1, 'Carla Ríos', '71234561', 4, '2026-11-27', '13:00:00', 2, 25.00, 'Tarjeta', 'web', 'asistio', '13:06:00', 1, '2026-11-22 13:38:00'),
(89, 'RES-00089', 4, 'Carlos Mendoza Castro', '74567894', 16, '2026-11-27', '13:00:00', 2, 25.00, 'Plin', 'web', 'asistio', '12:55:00', 9, '2026-11-25 10:57:00'),
(90, 'RES-00090', 2, 'Juan Carlos Pérez', '72345672', 1, '2026-11-28', '20:00:00', 3, 40.00, 'Plin', 'web', 'asistio', '20:11:00', 1, '2026-11-26 22:14:00'),
(91, 'RES-00091', 4, 'Carlos Mendoza Castro', '74567894', 16, '2026-11-28', '19:00:00', 4, 50.00, 'Plin', 'web', 'asistio', '19:06:00', 9, '2026-11-27 12:43:00'),
(92, 'RES-00092', 2, 'Juan Carlos Pérez', '72345672', 18, '2026-11-28', '21:00:00', 8, 100.00, 'Yape', 'web', 'asistio', '21:08:00', 9, '2026-11-22 09:15:00'),
(93, 'RES-00093', NULL, 'Diego Chávez', '58534300', 1, '2026-11-29', '21:00:00', 3, 40.00, 'Yape', 'telefono', 'asistio', '21:03:00', 1, '2026-11-24 21:01:00'),
(94, 'RES-00094', 2, 'Juan Carlos Pérez', '72345672', 2, '2026-11-29', '13:00:00', 4, 50.00, 'Yape', 'web', 'asistio', '13:12:00', 1, '2026-11-27 09:31:00'),
(95, 'RES-00095', 1, 'Carla Ríos', '71234561', 3, '2026-11-29', '20:30:00', 3, 40.00, 'Yape', 'web', 'asistio', '20:39:00', 1, '2026-11-23 22:40:00'),
(96, 'RES-00096', 3, 'María Rodríguez Silva', '73456783', 4, '2026-11-29', '19:30:00', 2, 25.00, 'Plin', 'web', 'asistio', '19:25:00', 1, '2026-11-27 11:47:00'),
(97, 'RES-00097', 2, 'Juan Carlos Pérez', '72345672', 7, '2026-11-29', '14:00:00', 4, 50.00, 'Yape', 'web', 'cancelada', NULL, NULL, '2026-11-23 11:46:00'),
(98, 'RES-00098', 1, 'Carla Ríos', '71234561', 9, '2026-11-29', '13:30:00', 2, 25.00, 'Yape', 'web', 'asistio', '13:34:00', 2, '2026-11-27 18:56:00'),
(99, 'RES-00099', 4, 'Carlos Mendoza Castro', '74567894', 10, '2026-11-29', '19:30:00', 4, 50.00, 'Plin', 'web', 'asistio', '19:35:00', 2, '2026-11-24 18:22:00'),
(100, 'RES-00100', NULL, 'Ricardo Mendoza', '75786882', 15, '2026-11-29', '13:00:00', 1, 15.00, 'Plin', 'telefono', 'asistio', '13:01:00', 9, '2026-11-28 14:31:00'),
(101, 'RES-00101', 3, 'María Rodríguez Silva', '73456783', 17, '2026-11-29', '12:00:00', 6, 60.00, 'Yape', 'web', 'asistio', '12:07:00', 9, '2026-11-24 12:58:00'),
(102, 'RES-00102', 3, 'María Rodríguez Silva', '73456783', 1, '2026-11-30', '13:00:00', 2, 25.00, 'Yape', 'web', 'no_asistio', NULL, NULL, '2026-11-28 09:51:00'),
(103, 'RES-00103', 2, 'Juan Carlos Pérez', '72345672', 2, '2026-11-30', '13:30:00', 4, 50.00, 'Yape', 'web', 'no_asistio', NULL, NULL, '2026-11-24 20:20:00'),
(104, 'RES-00104', NULL, 'Andrés Quispe', '41497087', 5, '2026-11-30', '14:00:00', 7, 100.00, 'Plin', 'telefono', 'no_asistio', NULL, 1, '2026-11-28 16:03:00'),
(105, 'RES-00105', 3, 'María Rodríguez Silva', '73456783', 11, '2026-11-30', '12:00:00', 6, 60.00, 'Tarjeta', 'web', 'no_asistio', NULL, NULL, '2026-11-29 10:17:00'),
(106, 'RES-00106', 1, 'Carla Ríos', '71234561', 16, '2026-11-30', '20:30:00', 2, 25.00, 'Yape', 'web', 'no_asistio', NULL, NULL, '2026-11-24 17:26:00'),
(107, 'RES-00107', NULL, 'Diego Chávez', '58534300', 17, '2026-11-30', '14:00:00', 7, 100.00, 'Yape', 'telefono', 'no_asistio', NULL, 9, '2026-11-29 22:28:00'),
(108, 'RES-00108', 4, 'Carlos Mendoza Castro', '74567894', 15, '2026-12-01', '14:00:00', 4, 50.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-29 22:30:00'),
(109, 'RES-00109', NULL, 'Carmen Vega', '55491917', 16, '2026-12-01', '19:30:00', 2, 25.00, 'Plin', 'telefono', 'cancelada', NULL, 9, '2026-11-25 19:21:00'),
(110, 'RES-00110', NULL, 'Sofía Castillo', '76691060', 2, '2026-12-02', '12:00:00', 3, 40.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-27 11:36:00'),
(111, 'RES-00111', 4, 'Carlos Mendoza Castro', '74567894', 7, '2026-12-02', '21:00:00', 2, 25.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-29 13:41:00'),
(112, 'RES-00112', 2, 'Juan Carlos Pérez', '72345672', 9, '2026-12-02', '13:30:00', 1, 15.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-28 15:44:00'),
(113, 'RES-00113', 2, 'Juan Carlos Pérez', '72345672', 10, '2026-12-02', '19:00:00', 2, 25.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-29 14:14:00'),
(114, 'RES-00114', 4, 'Carlos Mendoza Castro', '74567894', 14, '2026-12-02', '13:00:00', 4, 50.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-28 22:41:00'),
(115, 'RES-00115', 3, 'María Rodríguez Silva', '73456783', 15, '2026-12-02', '20:00:00', 4, 50.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-24 13:30:00'),
(116, 'RES-00116', 4, 'Carlos Mendoza Castro', '74567894', 17, '2026-12-02', '19:00:00', 5, 60.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-28 19:29:00'),
(117, 'RES-00117', NULL, 'Pedro Salinas', '53871898', 18, '2026-12-02', '21:00:00', 8, 100.00, 'Yape', 'telefono', 'confirmada', NULL, 9, '2026-11-26 22:43:00'),
(118, 'RES-00118', 2, 'Juan Carlos Pérez', '72345672', 2, '2026-12-03', '13:30:00', 1, 15.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-29 16:27:00'),
(119, 'RES-00119', 2, 'Juan Carlos Pérez', '72345672', 3, '2026-12-03', '19:00:00', 2, 25.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-26 16:43:00'),
(120, 'RES-00120', 3, 'María Rodríguez Silva', '73456783', 5, '2026-12-03', '13:30:00', 8, 100.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-26 18:28:00'),
(121, 'RES-00121', NULL, 'Jorge Ramos', '62082305', 6, '2026-12-03', '20:00:00', 8, 100.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-26 11:43:00'),
(122, 'RES-00122', NULL, 'Sofía Castillo', '76691060', 8, '2026-12-03', '20:00:00', 1, 15.00, 'Yape', 'telefono', 'confirmada', NULL, 2, '2026-11-28 18:29:00'),
(123, 'RES-00123', 4, 'Carlos Mendoza Castro', '74567894', 13, '2026-12-03', '19:30:00', 2, 25.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-28 18:09:00'),
(124, 'RES-00124', NULL, 'Miguel Ángel Ríos', '61818397', 17, '2026-12-03', '19:00:00', 8, 100.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-26 22:25:00'),
(125, 'RES-00125', 4, 'Carlos Mendoza Castro', '74567894', 3, '2026-12-04', '13:00:00', 2, 25.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-25 17:53:00'),
(126, 'RES-00126', NULL, 'Miguel Ángel Ríos', '61818397', 4, '2026-12-04', '14:00:00', 3, 40.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-27 17:28:00'),
(127, 'RES-00127', NULL, 'Diego Chávez', '58534300', 5, '2026-12-04', '13:30:00', 6, 60.00, 'Plin', 'telefono', 'confirmada', NULL, 1, '2026-11-28 12:17:00'),
(128, 'RES-00128', NULL, 'Valeria Núñez', '44665779', 10, '2026-12-04', '13:00:00', 1, 15.00, 'Plin', 'telefono', 'confirmada', NULL, 2, '2026-11-27 09:17:00'),
(129, 'RES-00129', NULL, 'Diego Chávez', '58534300', 13, '2026-12-04', '19:00:00', 2, 25.00, 'Yape', 'telefono', 'confirmada', NULL, 9, '2026-11-28 12:08:00'),
(130, 'RES-00130', 1, 'Carla Ríos', '71234561', 16, '2026-12-04', '13:00:00', 4, 50.00, 'Tarjeta', 'web', 'cancelada', NULL, NULL, '2026-11-27 09:05:00'),
(131, 'RES-00131', NULL, 'Sofía Castillo', '76691060', 18, '2026-12-04', '20:30:00', 6, 60.00, 'Yape', 'telefono', 'confirmada', NULL, 9, '2026-11-26 11:45:00'),
(132, 'RES-00132', 3, 'María Rodríguez Silva', '73456783', 1, '2026-12-05', '13:30:00', 3, 40.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-24 14:12:00'),
(133, 'RES-00133', 3, 'María Rodríguez Silva', '73456783', 9, '2026-12-05', '19:00:00', 2, 25.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-27 14:19:00'),
(134, 'RES-00134', 1, 'Carla Ríos', '71234561', 10, '2026-12-05', '19:00:00', 4, 50.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-27 11:10:00'),
(135, 'RES-00135', 3, 'María Rodríguez Silva', '73456783', 12, '2026-12-05', '19:30:00', 8, 100.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-28 12:58:00'),
(136, 'RES-00136', 4, 'Carlos Mendoza Castro', '74567894', 13, '2026-12-05', '12:00:00', 1, 15.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-26 17:06:00'),
(137, 'RES-00137', NULL, 'Ricardo Mendoza', '75786882', 14, '2026-12-05', '21:00:00', 2, 25.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-24 12:51:00'),
(138, 'RES-00138', NULL, 'Andrés Quispe', '41497087', 2, '2026-12-06', '20:00:00', 2, 25.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-26 21:08:00'),
(139, 'RES-00139', NULL, 'Ricardo Mendoza', '75786882', 5, '2026-12-06', '21:00:00', 7, 100.00, 'Plin', 'telefono', 'confirmada', NULL, 1, '2026-11-25 18:17:00'),
(140, 'RES-00140', 3, 'María Rodríguez Silva', '73456783', 10, '2026-12-06', '12:00:00', 4, 50.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-29 11:27:00'),
(141, 'RES-00141', NULL, 'Patricia León', '79745564', 16, '2026-12-06', '19:00:00', 2, 25.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-27 13:38:00'),
(142, 'RES-00142', NULL, 'Luis Torres', '74617421', 18, '2026-12-06', '12:00:00', 7, 100.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-25 15:25:00'),
(143, 'RES-00143', NULL, 'Luis Torres', '74617421', 10, '2026-12-07', '20:30:00', 2, 25.00, 'Yape', 'telefono', 'confirmada', NULL, 2, '2026-11-29 12:34:00'),
(144, 'RES-00144', 1, 'Carla Ríos', '71234561', 11, '2026-12-07', '13:00:00', 6, 60.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-26 12:26:00'),
(145, 'RES-00145', 3, 'María Rodríguez Silva', '73456783', 13, '2026-12-07', '21:00:00', 2, 25.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-25 17:13:00'),
(146, 'RES-00146', NULL, 'Patricia León', '79745564', 14, '2026-12-07', '13:00:00', 4, 50.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-26 21:23:00'),
(147, 'RES-00147', 4, 'Carlos Mendoza Castro', '74567894', 16, '2026-12-07', '13:00:00', 3, 40.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-29 14:27:00'),
(148, 'RES-00148', 2, 'Juan Carlos Pérez', '72345672', 17, '2026-12-07', '13:30:00', 8, 100.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-29 20:56:00'),
(149, 'RES-00149', NULL, 'Luis Torres', '74617421', 18, '2026-12-07', '13:00:00', 6, 60.00, 'Plin', 'telefono', 'confirmada', NULL, 9, '2026-11-27 15:47:00'),
(150, 'RES-00150', 1, 'Carla Ríos', '71234561', 5, '2026-12-08', '12:00:00', 5, 60.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-28 10:45:00'),
(151, 'RES-00151', 2, 'Juan Carlos Pérez', '72345672', 7, '2026-12-08', '19:00:00', 2, 25.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-24 17:49:00'),
(152, 'RES-00152', NULL, 'Gabriela Flores', '70856133', 14, '2026-12-08', '13:30:00', 2, 25.00, 'Yape', 'telefono', 'confirmada', NULL, 9, '2026-11-28 09:58:00'),
(153, 'RES-00153', 1, 'Carla Ríos', '71234561', 16, '2026-12-08', '19:00:00', 4, 50.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-24 21:15:00'),
(154, 'RES-00154', NULL, 'Patricia León', '79745564', 12, '2026-12-09', '19:00:00', 6, 60.00, 'Yape', 'telefono', 'confirmada', NULL, 2, '2026-11-28 10:22:00'),
(155, 'RES-00155', NULL, 'Gabriela Flores', '70856133', 16, '2026-12-09', '20:00:00', 4, 50.00, 'Yape', 'telefono', 'confirmada', NULL, 9, '2026-11-25 11:52:00'),
(156, 'RES-00156', 2, 'Juan Carlos Pérez', '72345672', 18, '2026-12-09', '21:00:00', 8, 100.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-24 22:37:00'),
(157, 'RES-00157', 1, 'Carla Ríos', '71234561', 4, '2026-12-10', '21:00:00', 2, 25.00, 'Plin', 'web', 'cancelada', NULL, NULL, '2026-11-27 19:48:00'),
(158, 'RES-00158', 4, 'Carlos Mendoza Castro', '74567894', 12, '2026-12-10', '13:00:00', 5, 60.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-29 19:26:00'),
(159, 'RES-00159', 1, 'Carla Ríos', '71234561', 17, '2026-12-10', '14:00:00', 6, 60.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-27 21:04:00'),
(160, 'RES-00160', NULL, 'Miguel Ángel Ríos', '61818397', 1, '2026-12-11', '19:00:00', 4, 50.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-29 21:49:00'),
(161, 'RES-00161', NULL, 'Diego Chávez', '58534300', 4, '2026-12-11', '13:30:00', 1, 15.00, 'Yape', 'telefono', 'confirmada', NULL, 1, '2026-11-25 15:39:00'),
(162, 'RES-00162', 4, 'Carlos Mendoza Castro', '74567894', 15, '2026-12-11', '19:30:00', 4, 50.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-11-26 12:23:00'),
(163, 'RES-00163', NULL, 'Diego Chávez', '58534300', 10, '2026-12-12', '12:00:00', 2, 25.00, 'Plin', 'telefono', 'confirmada', NULL, 2, '2026-11-26 20:51:00'),
(164, 'RES-00164', 1, 'Carla Ríos', '71234561', 12, '2026-12-12', '19:30:00', 5, 60.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-26 10:55:00'),
(165, 'RES-00165', 4, 'Carlos Mendoza Castro', '74567894', 14, '2026-12-13', '13:00:00', 4, 50.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-28 10:08:00'),
(166, 'RES-00166', 1, 'Carla Ríos', '71234561', 12, '2026-12-14', '19:30:00', 5, 60.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-11-28 18:48:00'),
(167, 'RES-00167', NULL, 'asdww', '12312342', 1, '2026-12-03', '15:00:00', 3, 40.00, 'Yape', 'telefono', 'cancelada', NULL, 9, '2026-11-30 21:32:49'),
(168, 'RES-00168', 1, 'Carla Ríos', '71234561', 3, '2026-12-02', '19:00:00', 3, 40.00, 'Tarjeta', 'web', 'confirmada', NULL, NULL, '2026-11-30 21:40:03'),
(169, 'RES-00169', NULL, 'asdww', '12312342', 1, '2026-11-30', '16:00:00', 2, 25.00, 'Yape', 'telefono', 'no_asistio', NULL, 9, '2026-11-30 21:41:22'),
(170, 'RES-00170', NULL, 'hola2', '12312342', 19, '2026-12-03', '16:00:00', 5, 60.00, 'Yape', 'telefono', 'cancelada', NULL, 9, '2026-12-01 00:34:51'),
(171, 'RES-00171', 1, 'Carla Ríos', '71234561', 5, '2026-12-02', '18:00:00', 8, 100.00, 'Plin', 'web', 'confirmada', NULL, NULL, '2026-12-01 00:43:18'),
(172, 'RES-00172', 1, 'Carla Ríos', '71234561', 7, '2026-12-26', '18:00:00', 1, 15.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-12-01 00:45:43'),
(173, 'RES-00173', 1, 'Carla Ríos', '71234561', 1, '2026-12-02', '17:00:00', 2, 25.00, 'Yape', 'web', 'confirmada', NULL, NULL, '2026-12-01 01:13:39');


DELIMITER $$
CREATE TRIGGER `trg_reserva_faltas` AFTER UPDATE ON `reserva` FOR EACH ROW BEGIN
  IF NEW.idcliente IS NOT NULL AND NEW.estadoreserva <> OLD.estadoreserva THEN
    IF NEW.estadoreserva = 'no_asistio' THEN
      UPDATE cliente
         SET estadocliente  = IF(faltasseguidas + 1 >= 3, 0, estadocliente),
             faltasseguidas = faltasseguidas + 1
       WHERE idcliente = NEW.idcliente;
    ELSEIF NEW.estadoreserva = 'asistio' THEN
      UPDATE cliente SET faltasseguidas = 0 WHERE idcliente = NEW.idcliente;
    END IF;
  END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_reserva_ventas` AFTER UPDATE ON `reserva` FOR EACH ROW BEGIN
  DECLARE v_tipo VARCHAR(30);

  IF NEW.estadoreserva <> OLD.estadoreserva AND NEW.estadoreserva IN ('no_asistio', 'cancelada') THEN
    IF NEW.estadoreserva = 'no_asistio' THEN
      SET v_tipo = 'retencion_noshow';
    ELSEIF NEW.fechareserva <= CURDATE() THEN
      SET v_tipo = 'retencion_cancelacion';
    ELSE
      SET v_tipo = 'reembolso';
    END IF;

    INSERT INTO venta (fecha, idsede, tipo, idreserva, cliente, detalle, metodopago, monto, idtrabajador)
    VALUES (NOW(),
            (SELECT idsede FROM mesa WHERE idmesa = NEW.idmesa),
            v_tipo,
            NEW.idreserva, NEW.nombrecliente, CONCAT('Reserva ', NEW.codigo),
            NEW.metodopago, NEW.montoadelanto, NEW.idtrabajador);
  END IF;
END
$$
DELIMITER ;


CREATE TABLE `sede` (
  `idsede` int(11) NOT NULL,
  `codigo` varchar(20) NOT NULL,
  `nombre` varchar(100) NOT NULL,
  `direccion` varchar(200) NOT NULL,
  `telefono` varchar(20) NOT NULL,
  `anexo` varchar(20) DEFAULT NULL,
  `estadosede` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `sede` (`idsede`, `codigo`, `nombre`, `direccion`, `telefono`, `anexo`, `estadosede`) VALUES
(1, 'miraflores', 'Sede Miraflores - Larco', 'Av. José Larco 850, Miraflores', '(01) 480-0777', 'Anexo 1', 1),
(2, 'surco', 'Sede Surco - Chacarilla', 'Av. Caminos del Inca 1240, Surco', '(01) 480-0777', 'Anexo 2', 1),
(3, 'olivos', 'Sede Los Olivos - Mayolo', 'Av. Antúnez de Mayolo 1020, Los Olivos', '(01) 480-0777', 'Anexo 3', 1);



CREATE TABLE `tarifa` (
  `idtarifa` int(11) NOT NULL,
  `tipomesa` enum('normal','familiar') NOT NULL,
  `personasmax` int(2) NOT NULL,
  `monto` decimal(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `tarifa` (`idtarifa`, `tipomesa`, `personasmax`, `monto`) VALUES
(1, 'normal', 1, 15.00),
(2, 'normal', 2, 25.00),
(3, 'normal', 3, 40.00),
(4, 'normal', 4, 50.00),
(5, 'familiar', 6, 60.00),
(6, 'familiar', 8, 100.00);


CREATE TABLE `trabajador` (
  `idtrabajador` int(11) NOT NULL,
  `dni` varchar(8) NOT NULL,
  `nombres` varchar(200) NOT NULL,
  `telefono` varchar(20) NOT NULL,
  `correo` varchar(120) NOT NULL,
  `usuario` varchar(50) NOT NULL,
  `clave` varchar(255) NOT NULL,
  `cargo` varchar(80) NOT NULL,
  `turno` varchar(80) NOT NULL,
  `idsede` int(11) DEFAULT NULL,
  `estadotrabajador` tinyint(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `trabajador` (`idtrabajador`, `dni`, `nombres`, `telefono`, `correo`, `usuario`, `clave`, `cargo`, `turno`, `idsede`, `estadotrabajador`) VALUES
(1, '45678912', 'Luis Paredes', '987333444', 'recepcion@brasayfuego.pe', 'recepcion', '$2y$10$QUulFCThxGiyhojwPkdy7.kJTPtyazGUv9ZlbM9d2JaVSY5E2CLGa', 'Recepción', 'Noche (16:00 hrs - 22:00 hrs)', 1, 1),
(2, '72849103', 'Carlos Ruiz Paredes', '987333555', 'carlos.ruiz@brasayfuego.pe', 'cruiz', '$2y$10$QUulFCThxGiyhojwPkdy7.kJTPtyazGUv9ZlbM9d2JaVSY5E2CLGa', 'Recepción', 'Noche (16:00 hrs - 22:00 hrs)', 2, 1),
(3, '75920184', 'Ana Gutiérrez Torres', '987444101', 'ana.gutierrez@brasayfuego.pe', 'agutierrez', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Cajero', 'Noche (16:00 hrs - 22:00 hrs)', 1, 1),
(4, '71039482', 'Miguel Benítez Castro', '987444102', 'miguel.benitez@brasayfuego.pe', 'mbenitez', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Chef', 'Noche (16:00 hrs - 22:00 hrs)', 3, 1),
(5, '70451236', 'Rosa Quispe Huamán', '987444103', 'rosa.quispe@brasayfuego.pe', 'rquispe', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Mozo', 'Tarde (10:00 hrs - 16:00 hrs)', 1, 1),
(6, '73582914', 'Diego Salazar Rojas', '987444104', 'diego.salazar@brasayfuego.pe', 'dsalazar', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Mozo', 'Noche (16:00 hrs - 22:00 hrs)', 2, 1),
(7, '76014528', 'Lucía Fernández Vega', '987444105', 'lucia.fernandez@brasayfuego.pe', 'lfernandez', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Chef', 'Tarde (10:00 hrs - 16:00 hrs)', 2, 1),
(8, '72236810', 'Jorge Castillo Ramos', '987444106', 'jorge.castillo@brasayfuego.pe', 'jcastillo', '$2y$10$hmH85iDsMaMr82Qf9CXv6OHEyET3tSgJ7oSnGCB4SjILJquNBPjDe', 'Supervisor de sede', 'Noche (16:00 hrs - 22:00 hrs)', 3, 1),
(9, '40123456', 'Admin General', '987111222', 'admin@brasayfuego.pe', 'admin', '$2y$10$5pX4e42HlWKwOv5dCQ39XO59ZZ4KfNPUbdZRggHPAfLo697/70yi6', 'Administrador', 'Tarde (10:00 hrs - 16:00 hrs)', NULL, 1);


CREATE TABLE `venta` (
  `idventa` int(11) NOT NULL,
  `fecha` datetime NOT NULL DEFAULT current_timestamp(),
  `idsede` int(11) NOT NULL,
  `tipo` enum('reserva_consumo','venta_directa','pedido_recojo','retencion_noshow','retencion_cancelacion','reembolso') NOT NULL,
  `idreserva` int(11) DEFAULT NULL,
  `cliente` varchar(200) NOT NULL,
  `detalle` varchar(150) DEFAULT NULL,
  `metodopago` varchar(30) NOT NULL,
  `monto` decimal(10,2) NOT NULL,
  `idtrabajador` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;


INSERT INTO `venta` (`idventa`, `fecha`, `idsede`, `tipo`, `idreserva`, `cliente`, `detalle`, `metodopago`, `monto`, `idtrabajador`) VALUES
(1, '2026-11-30 19:37:12', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 49.90, 1),
(2, '2026-11-30 21:13:12', 3, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-44462', 'Yape', 89.90, NULL),
(3, '2026-11-30 19:15:12', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-95631', 'Yape', 80.90, NULL),
(4, '2026-11-30 18:45:12', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 134.90, 2),
(5, '2026-11-30 18:44:12', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 26.90, 9),
(6, '2026-11-30 20:42:12', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-95107', 'Yape', 102.90, NULL),
(7, '2026-11-30 20:38:12', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 29.90, 9),
(8, '2026-11-30 20:18:12', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 113.90, 1),
(9, '2026-11-30 20:15:12', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 75.90, 9),
(10, '2026-11-30 19:53:12', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 25.90, 1),
(11, '2026-11-29 10:09:00', 3, 'reembolso', 109, 'Carmen Vega', 'Reserva RES-00109', 'Plin', 25.00, 9),
(12, '2026-11-29 12:07:00', 1, 'reembolso', 157, 'Carla Ríos', 'Reserva RES-00157', 'Plin', 25.00, 1),
(13, '2026-11-29 12:30:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-28568', 'Yape', 54.90, NULL),
(14, '2026-11-29 12:31:00', 2, 'retencion_cancelacion', 97, 'Juan Carlos Pérez', 'Reserva RES-00097', 'Yape', 50.00, 2),
(15, '2026-11-29 12:40:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-48316', 'Yape', 43.90, NULL),
(16, '2026-11-29 13:49:00', 3, 'reserva_consumo', 101, 'María Rodríguez Silva', 'Mesa #5', 'Yape', 432.90, 9),
(17, '2026-11-29 14:03:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 44.90, 1),
(18, '2026-11-29 14:29:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 160.90, 1),
(19, '2026-11-29 14:43:00', 1, 'reserva_consumo', 94, 'Juan Carlos Pérez', 'Mesa #2', 'Yape', 194.90, 1),
(20, '2026-11-29 14:49:00', 2, 'reserva_consumo', 98, 'Carla Ríos', 'Mesa #3', 'Tarjeta', 85.90, 2),
(21, '2026-11-29 14:49:00', 3, 'reserva_consumo', 100, 'Ricardo Mendoza', 'Mesa #3', 'Efectivo', 80.90, 9),
(22, '2026-11-29 15:07:00', 1, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-10481', 'Tarjeta', 41.90, NULL),
(23, '2026-11-29 15:13:00', 3, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-87669', 'Yape', 78.90, NULL),
(24, '2026-11-29 15:14:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 40.90, 1),
(25, '2026-11-29 15:40:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 18.90, 2),
(26, '2026-11-29 16:12:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 115.90, 1),
(27, '2026-11-29 16:24:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 81.90, 2),
(28, '2026-11-29 16:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 139.90, 1),
(29, '2026-11-29 17:12:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 114.90, 9),
(30, '2026-11-29 17:18:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 28.90, 1),
(31, '2026-11-29 17:22:00', 1, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-54202', 'Tarjeta', 113.90, NULL),
(32, '2026-11-29 18:02:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 131.90, 9),
(33, '2026-11-29 18:45:00', 3, 'reembolso', 130, 'Carla Ríos', 'Reserva RES-00130', 'Tarjeta', 50.00, 9),
(34, '2026-11-29 19:18:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 130.90, 2),
(35, '2026-11-29 20:35:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 47.90, 9),
(36, '2026-11-29 20:40:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 130.90, 2),
(37, '2026-11-29 20:51:00', 2, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-48497', 'Tarjeta', 41.90, NULL),
(38, '2026-11-29 21:01:00', 1, 'reserva_consumo', 96, 'María Rodríguez Silva', 'Mesa #4', 'Yape', 105.90, 1),
(39, '2026-11-29 21:01:00', 3, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-78536', 'Yape', 103.90, NULL),
(40, '2026-11-29 21:19:00', 2, 'reserva_consumo', 99, 'Carlos Mendoza Castro', 'Mesa #4', 'Tarjeta', 246.90, 2),
(41, '2026-11-29 21:23:00', 3, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-75283', 'Yape', 49.90, NULL),
(42, '2026-11-29 21:32:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 109.90, 9),
(43, '2026-11-29 21:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 109.90, 1),
(44, '2026-11-29 21:56:00', 1, 'reserva_consumo', 95, 'Carla Ríos', 'Mesa #3', 'Tarjeta', 187.90, 1),
(45, '2026-11-29 22:20:00', 1, 'reserva_consumo', 93, 'Diego Chávez', 'Mesa #1', 'Plin', 148.90, 1),
(46, '2026-11-20 12:22:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 155.90, 1),
(47, '2026-11-20 12:38:00', 3, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-36882', 'Plin', 89.90, NULL),
(48, '2026-11-20 13:19:00', 3, 'reserva_consumo', 43, 'Juan Carlos Pérez', 'Mesa #1', 'Yape', 205.90, 9),
(49, '2026-11-20 13:25:00', 3, 'reserva_consumo', 44, 'Valeria Núñez', 'Mesa #3', 'Tarjeta', 74.90, 9),
(50, '2026-11-20 13:30:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-67300', 'Plin', 72.90, NULL),
(51, '2026-11-20 13:31:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 96.90, 2),
(52, '2026-11-20 14:08:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-94372', 'Tarjeta', 89.90, NULL),
(53, '2026-11-20 14:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 157.90, 1),
(54, '2026-11-20 14:47:00', 2, 'reserva_consumo', 41, 'Carla Ríos', 'Mesa #3', 'Yape', 74.90, 2),
(55, '2026-11-20 14:59:00', 1, 'reserva_consumo', 40, 'Ricardo Mendoza', 'Mesa #6', 'Yape', 444.90, 1),
(56, '2026-11-20 15:03:00', 2, 'reserva_consumo', 42, 'Juan Carlos Pérez', 'Mesa #6', 'Tarjeta', 288.90, 2),
(57, '2026-11-20 15:31:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 75.90, 9),
(58, '2026-11-20 15:53:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 125.90, 9),
(59, '2026-11-20 15:59:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-73942', 'Tarjeta', 90.90, NULL),
(60, '2026-11-20 16:03:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 60.90, 2),
(61, '2026-11-20 16:11:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 148.90, 2),
(62, '2026-11-20 16:19:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 34.90, 1),
(63, '2026-11-20 16:29:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 42.90, 9),
(64, '2026-11-20 17:23:00', 1, 'reembolso', 46, 'Carla Ríos', 'Reserva RES-00046', 'Plin', 50.00, 1),
(65, '2026-11-20 17:44:00', 1, 'retencion_cancelacion', 37, 'Carla Ríos', 'Reserva RES-00037', 'Yape', 25.00, 1),
(66, '2026-11-20 18:42:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 33.90, 2),
(67, '2026-11-20 18:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 107.90, 1),
(68, '2026-11-20 19:15:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 144.90, 9),
(69, '2026-11-20 19:37:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 105.90, 9),
(70, '2026-11-20 19:39:00', 1, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-71622', 'Plin', 37.90, NULL),
(71, '2026-11-20 19:50:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 118.90, 1),
(72, '2026-11-20 19:53:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 150.90, 1),
(73, '2026-11-20 19:55:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-19420', 'Tarjeta', 67.90, NULL),
(74, '2026-11-20 20:04:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-64953', 'Tarjeta', 32.90, NULL),
(75, '2026-11-20 20:47:00', 1, 'reserva_consumo', 39, 'Carla Ríos', 'Mesa #5', 'Plin', 499.90, 1),
(76, '2026-11-20 20:52:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 31.90, 2),
(77, '2026-11-20 21:31:00', 3, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-66024', 'Tarjeta', 115.90, NULL),
(78, '2026-11-20 21:37:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 89.90, 2),
(79, '2026-11-20 22:00:00', 1, 'reserva_consumo', 36, 'Carla Ríos', 'Mesa #2', 'Plin', 238.90, 1),
(80, '2026-11-20 22:10:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 30.90, 2),
(81, '2026-11-20 22:15:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 55.90, 9),
(82, '2026-11-20 22:22:00', 3, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-11455', 'Yape', 43.90, NULL),
(83, '2026-11-20 22:43:00', 1, 'reserva_consumo', 38, 'Carlos Mendoza Castro', 'Mesa #4', 'Efectivo', 97.90, 1),
(84, '2026-11-20 22:47:00', 3, 'reserva_consumo', 45, 'Miguel Ángel Ríos', 'Mesa #4', 'Efectivo', 222.90, 9),
(85, '2026-11-19 10:39:00', 1, 'retencion_cancelacion', 27, 'Fernando Rojas', 'Reserva RES-00027', 'Plin', 40.00, 1),
(86, '2026-11-19 12:14:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 81.90, 9),
(87, '2026-11-19 12:31:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 39.90, 2),
(88, '2026-11-19 12:49:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 49.90, 2),
(89, '2026-11-19 13:27:00', 3, 'reserva_consumo', 33, 'Andrés Quispe', 'Mesa #2', 'Tarjeta', 65.90, 9),
(90, '2026-11-19 13:35:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 159.90, 9),
(91, '2026-11-19 13:46:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 110.90, 1),
(92, '2026-11-19 14:13:00', 2, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-70288', 'Tarjeta', 88.90, NULL),
(93, '2026-11-19 14:29:00', 2, 'reserva_consumo', 30, 'Carlos Mendoza Castro', 'Mesa #1', 'Yape', 238.90, 2),
(94, '2026-11-19 15:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 77.90, 1),
(95, '2026-11-19 17:41:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 124.90, 9),
(96, '2026-11-19 18:11:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 36.90, 9),
(97, '2026-11-19 19:45:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-64823', 'Yape', 84.90, NULL),
(98, '2026-11-19 19:55:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 156.90, 2),
(99, '2026-11-19 20:35:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 47.90, 2),
(100, '2026-11-19 20:37:00', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-13357', 'Tarjeta', 35.90, NULL),
(101, '2026-11-19 20:46:00', 3, 'retencion_noshow', 34, 'Ricardo Mendoza', 'Reserva RES-00034', 'Plin', 40.00, 9),
(102, '2026-11-19 20:47:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 137.90, 9),
(103, '2026-11-19 21:16:00', 1, 'reserva_consumo', 26, 'Ricardo Mendoza', 'Mesa #2', 'Plin', 46.90, 1),
(104, '2026-11-19 21:23:00', 3, 'reserva_consumo', 35, 'Carmen Vega', 'Mesa #5', 'Tarjeta', 604.90, 9),
(105, '2026-11-19 22:00:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 57.90, 1),
(106, '2026-11-19 22:03:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 128.90, 9),
(107, '2026-11-19 22:16:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 137.90, 9),
(108, '2026-11-19 22:31:00', 2, 'reserva_consumo', 31, 'Carmen Vega', 'Mesa #2', 'Efectivo', 187.90, 2),
(109, '2026-11-19 22:37:00', 1, 'reserva_consumo', 28, 'Carla Ríos', 'Mesa #5', 'Yape', 460.90, 1),
(110, '2026-11-19 22:40:00', 1, 'reserva_consumo', 29, 'Gabriela Flores', 'Mesa #6', 'Plin', 426.90, 1),
(111, '2026-11-18 10:27:00', 2, 'reembolso', 32, 'Carla Ríos', 'Reserva RES-00032', 'Tarjeta', 60.00, 2),
(112, '2026-11-18 12:52:00', 2, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-14634', 'Plin', 109.90, NULL),
(113, '2026-11-18 13:02:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-12172', 'Yape', 107.90, NULL),
(114, '2026-11-18 13:37:00', 3, 'reserva_consumo', 22, 'Carlos Mendoza Castro', 'Mesa #3', 'Plin', 226.90, 9),
(115, '2026-11-18 13:41:00', 3, 'reserva_consumo', 25, 'María Rodríguez Silva', 'Mesa #6', 'Plin', 300.90, 9),
(116, '2026-11-18 14:13:00', 3, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-37004', 'Yape', 39.90, NULL),
(117, '2026-11-18 15:38:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 33.90, 9),
(118, '2026-11-18 15:53:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 55.90, 9),
(119, '2026-11-18 15:54:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 133.90, 2),
(120, '2026-11-18 16:12:00', 2, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-99062', 'Plin', 67.90, NULL),
(121, '2026-11-18 17:31:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 102.90, 2),
(122, '2026-11-18 17:31:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 49.90, 9),
(123, '2026-11-18 17:55:00', 2, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-70977', 'Plin', 50.90, NULL),
(124, '2026-11-18 18:00:00', 3, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-22039', 'Yape', 72.90, NULL),
(125, '2026-11-18 18:14:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 119.90, 1),
(126, '2026-11-18 18:35:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 103.90, 2),
(127, '2026-11-18 19:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 68.90, 9),
(128, '2026-11-18 19:22:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 107.90, 1),
(129, '2026-11-18 19:22:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 89.90, 1),
(130, '2026-11-18 19:25:00', 1, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-83759', 'Yape', 110.90, NULL),
(131, '2026-11-18 19:46:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-11871', 'Plin', 45.90, NULL),
(132, '2026-11-18 19:54:00', 1, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-69966', 'Tarjeta', 47.90, NULL),
(133, '2026-11-18 20:23:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 64.90, 1),
(134, '2026-11-18 20:25:00', 3, 'reserva_consumo', 23, 'Juan Carlos Pérez', 'Mesa #4', 'Tarjeta', 202.90, 9),
(135, '2026-11-18 20:28:00', 2, 'reserva_consumo', 20, 'María Rodríguez Silva', 'Mesa #5', 'Efectivo', 390.90, 2),
(136, '2026-11-18 20:44:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-13591', 'Tarjeta', 69.90, NULL),
(137, '2026-11-18 20:51:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-46950', 'Tarjeta', 100.90, NULL),
(138, '2026-11-18 21:10:00', 1, 'reserva_consumo', 18, 'María Rodríguez Silva', 'Mesa #6', 'Efectivo', 420.90, 1),
(139, '2026-11-18 21:38:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 47.90, 2),
(140, '2026-11-18 22:12:00', 3, 'reserva_consumo', 24, 'Carlos Mendoza Castro', 'Mesa #5', 'Plin', 370.90, 9),
(141, '2026-11-18 22:37:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 49.90, 9),
(142, '2026-11-18 22:41:00', 2, 'reserva_consumo', 19, 'Diego Chávez', 'Mesa #2', 'Efectivo', 184.90, 2),
(143, '2026-11-18 22:50:00', 3, 'reserva_consumo', 21, 'Carlos Mendoza Castro', 'Mesa #2', 'Yape', 89.90, 9),
(144, '2026-11-17 12:16:00', 1, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-98291', 'Yape', 61.90, NULL),
(145, '2026-11-17 12:21:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-77083', 'Tarjeta', 118.90, NULL),
(146, '2026-11-17 12:35:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 142.90, 2),
(147, '2026-11-17 13:04:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 131.90, 9),
(148, '2026-11-17 13:33:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 24.90, 1),
(149, '2026-11-17 13:46:00', 1, 'reserva_consumo', 10, 'Fernando Rojas', 'Mesa #5', 'Yape', 276.90, 1),
(150, '2026-11-17 13:48:00', 2, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-10546', 'Yape', 116.90, NULL),
(151, '2026-11-17 13:51:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 142.90, 9),
(152, '2026-11-17 14:04:00', 2, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-20313', 'Plin', 81.90, NULL),
(153, '2026-11-17 14:25:00', 1, 'reembolso', 17, 'Juan Carlos Pérez', 'Reserva RES-00017', 'Tarjeta', 50.00, 1),
(154, '2026-11-17 14:52:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 97.90, 1),
(155, '2026-11-17 15:20:00', 2, 'reserva_consumo', 13, 'Carla Ríos', 'Mesa #4', 'Yape', 254.90, 2),
(156, '2026-11-17 16:00:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 125.90, 1),
(157, '2026-11-17 16:13:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 27.90, 1),
(158, '2026-11-17 16:28:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 159.90, 9),
(159, '2026-11-17 16:42:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 90.90, 9),
(160, '2026-11-17 16:45:00', 3, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-39502', 'Plin', 47.90, NULL),
(161, '2026-11-17 17:18:00', 1, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-82680', 'Plin', 92.90, NULL),
(162, '2026-11-17 17:27:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 91.90, 2),
(163, '2026-11-17 18:41:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-53772', 'Plin', 99.90, NULL),
(164, '2026-11-17 18:43:00', 1, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-20024', 'Yape', 103.90, NULL),
(165, '2026-11-17 18:49:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 106.90, 2),
(166, '2026-11-17 19:16:00', 2, 'retencion_noshow', 14, 'Fernando Rojas', 'Reserva RES-00014', 'Plin', 60.00, 2),
(167, '2026-11-17 19:23:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 18.90, 1),
(168, '2026-11-17 19:54:00', 3, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-94130', 'Tarjeta', 109.90, NULL),
(169, '2026-11-17 20:15:00', 3, 'reserva_consumo', 15, 'María Rodríguez Silva', 'Mesa #1', 'Efectivo', 125.90, 9),
(170, '2026-11-17 20:30:00', 2, 'reserva_consumo', 11, 'Juan Carlos Pérez', 'Mesa #1', 'Tarjeta', 174.90, 2),
(171, '2026-11-17 20:32:00', 3, 'reserva_consumo', 16, 'Carmen Vega', 'Mesa #6', 'Plin', 300.90, 9),
(172, '2026-11-17 20:55:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 59.90, 1),
(173, '2026-11-17 21:11:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-42253', 'Yape', 114.90, NULL),
(174, '2026-11-17 21:16:00', 1, 'retencion_noshow', 9, 'Pedro Salinas', 'Reserva RES-00009', 'Yape', 25.00, 1),
(175, '2026-11-17 21:17:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 109.90, 2),
(176, '2026-11-17 22:06:00', 1, 'reserva_consumo', 8, 'Juan Carlos Pérez', 'Mesa #1', 'Yape', 51.90, 1),
(177, '2026-11-17 22:29:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 105.90, 1),
(178, '2026-11-17 22:31:00', 2, 'reserva_consumo', 12, 'Carla Ríos', 'Mesa #3', 'Yape', 278.90, 2),
(179, '2026-11-17 22:46:00', 3, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-87505', 'Yape', 36.90, NULL),
(180, '2026-11-17 22:51:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 41.90, 9),
(181, '2026-11-16 12:07:00', 3, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-63417', 'Plin', 88.90, NULL),
(182, '2026-11-16 12:27:00', 3, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-86624', 'Yape', 91.90, NULL),
(183, '2026-11-16 12:41:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 101.90, 9),
(184, '2026-11-16 13:01:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 122.90, 2),
(185, '2026-11-16 13:44:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 148.90, 2),
(186, '2026-11-16 13:45:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 72.90, 1),
(187, '2026-11-16 14:58:00', 2, 'reserva_consumo', 4, 'Carla Ríos', 'Mesa #2', 'Plin', 119.90, 2),
(188, '2026-11-16 15:05:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-85192', 'Yape', 64.90, NULL),
(189, '2026-11-16 15:40:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 66.90, 2),
(190, '2026-11-16 15:57:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 155.90, 1),
(191, '2026-11-16 16:10:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 132.90, 9),
(192, '2026-11-16 17:02:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 23.90, 2),
(193, '2026-11-16 17:11:00', 1, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-48255', 'Plin', 110.90, NULL),
(194, '2026-11-16 18:53:00', 2, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-66455', 'Plin', 34.90, NULL),
(195, '2026-11-16 19:04:00', 2, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-55747', 'Yape', 96.90, NULL),
(196, '2026-11-16 19:15:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-86401', 'Tarjeta', 70.90, NULL),
(197, '2026-11-16 19:22:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 27.90, 9),
(198, '2026-11-16 19:46:00', 3, 'retencion_noshow', 6, 'Ana Lucía Paredes', 'Reserva RES-00006', 'Yape', 25.00, 9),
(199, '2026-11-16 20:17:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 56.90, 1),
(200, '2026-11-16 20:24:00', 2, 'reserva_consumo', 3, 'Diego Chávez', 'Mesa #1', 'Efectivo', 286.90, 2),
(201, '2026-11-16 20:28:00', 2, 'reserva_consumo', 5, 'Carla Ríos', 'Mesa #5', 'Efectivo', 336.90, 2),
(202, '2026-11-16 21:15:00', 2, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-13501', 'Yape', 36.90, NULL),
(203, '2026-11-16 21:16:00', 1, 'retencion_noshow', 2, 'Luis Torres', 'Reserva RES-00002', 'Plin', 60.00, 1),
(204, '2026-11-16 21:29:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-35666', 'Tarjeta', 102.90, NULL),
(205, '2026-11-16 21:46:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-62344', 'Yape', 114.90, NULL),
(206, '2026-11-16 22:00:00', 3, 'reserva_consumo', 7, 'Carla Ríos', 'Mesa #2', 'Yape', 74.90, 9),
(207, '2026-11-16 22:28:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 102.90, 2),
(208, '2026-11-16 22:31:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 49.90, 1),
(209, '2026-11-16 22:40:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 117.90, 1),
(210, '2026-11-16 22:41:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 149.90, 1),
(211, '2026-11-16 22:45:00', 1, 'reserva_consumo', 1, 'Ricardo Mendoza', 'Mesa #1', 'Yape', 130.90, 1),
(212, '2026-11-16 22:51:00', 1, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-22146', 'Plin', 52.90, NULL),
(213, '2026-11-15 12:40:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 156.90, 9),
(214, '2026-11-15 12:53:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-35400', 'Plin', 63.90, NULL),
(215, '2026-11-15 13:01:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 88.90, 9),
(216, '2026-11-15 13:52:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 98.90, 9),
(217, '2026-11-15 14:46:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-16568', 'Yape', 70.90, NULL),
(218, '2026-11-15 15:34:00', 2, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-21579', 'Tarjeta', 87.90, NULL),
(219, '2026-11-15 15:40:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 124.90, 9),
(220, '2026-11-15 16:49:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 21.90, 1),
(221, '2026-11-15 17:25:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-58150', 'Tarjeta', 99.90, NULL),
(222, '2026-11-15 18:13:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 86.90, 1),
(223, '2026-11-15 19:21:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 93.90, 2),
(224, '2026-11-15 19:31:00', 1, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-19677', 'Yape', 84.90, NULL),
(225, '2026-11-15 20:05:00', 3, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-35326', 'Plin', 90.90, NULL),
(226, '2026-11-15 20:11:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 37.90, 9),
(227, '2026-11-15 20:46:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 128.90, 1),
(228, '2026-11-15 21:00:00', 2, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-98236', 'Plin', 97.90, NULL),
(229, '2026-11-15 21:01:00', 3, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-42340', 'Tarjeta', 47.90, NULL),
(230, '2026-11-15 21:06:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 139.90, 1),
(231, '2026-11-15 21:33:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 142.90, 2),
(232, '2026-11-15 22:36:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 97.90, 2),
(233, '2026-11-15 22:46:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 114.90, 9),
(234, '2026-11-15 22:57:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 89.90, 9),
(235, '2026-11-14 12:48:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 118.90, 9),
(236, '2026-11-14 12:52:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 158.90, 9),
(237, '2026-11-14 13:01:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 47.90, 1),
(238, '2026-11-14 13:08:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 51.90, 1),
(239, '2026-11-14 14:01:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-62094', 'Tarjeta', 92.90, NULL),
(240, '2026-11-14 14:04:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 77.90, 9),
(241, '2026-11-14 14:13:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 56.90, 9),
(242, '2026-11-14 14:31:00', 3, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-46738', 'Plin', 113.90, NULL),
(243, '2026-11-14 14:38:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 51.90, 1),
(244, '2026-11-14 14:39:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 125.90, 1),
(245, '2026-11-14 14:56:00', 3, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-82836', 'Tarjeta', 83.90, NULL),
(246, '2026-11-14 15:30:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 152.90, 1),
(247, '2026-11-14 16:03:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 19.90, 2),
(248, '2026-11-14 16:22:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 24.90, 2),
(249, '2026-11-14 18:07:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 45.90, 2),
(250, '2026-11-14 18:28:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-10089', 'Yape', 92.90, NULL),
(251, '2026-11-14 19:08:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 154.90, 9),
(252, '2026-11-14 19:41:00', 1, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-81827', 'Tarjeta', 45.90, NULL),
(253, '2026-11-14 19:55:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 133.90, 1),
(254, '2026-11-14 20:56:00', 3, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-99253', 'Plin', 26.90, NULL),
(255, '2026-11-14 22:37:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 99.90, 1),
(256, '2026-11-14 22:49:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 100.90, 9),
(257, '2026-11-13 13:07:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 111.90, 1),
(258, '2026-11-13 13:09:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 51.90, 2),
(259, '2026-11-13 13:37:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 89.90, 1),
(260, '2026-11-13 13:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 118.90, 1),
(261, '2026-11-13 13:47:00', 2, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-18594', 'Yape', 32.90, NULL),
(262, '2026-11-13 14:36:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 49.90, 2),
(263, '2026-11-13 16:01:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 50.90, 9),
(264, '2026-11-13 16:46:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 51.90, 1),
(265, '2026-11-13 16:48:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-27909', 'Plin', 36.90, NULL),
(266, '2026-11-13 17:13:00', 2, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-69643', 'Tarjeta', 83.90, NULL),
(267, '2026-11-13 17:51:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 55.90, 2),
(268, '2026-11-13 18:27:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 52.90, 9),
(269, '2026-11-13 18:47:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 104.90, 2),
(270, '2026-11-13 19:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 106.90, 1),
(271, '2026-11-13 20:24:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-16525', 'Tarjeta', 43.90, NULL),
(272, '2026-11-13 20:37:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 152.90, 1),
(273, '2026-11-13 21:48:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-52477', 'Yape', 34.90, NULL),
(274, '2026-11-13 21:54:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 73.90, 9),
(275, '2026-11-13 22:04:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 101.90, 9),
(276, '2026-11-13 22:54:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 62.90, 2),
(277, '2026-11-13 22:55:00', 3, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-90537', 'Yape', 62.90, NULL),
(278, '2026-11-12 12:20:00', 2, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-98007', 'Yape', 54.90, NULL),
(279, '2026-11-12 12:20:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 25.90, 9),
(280, '2026-11-12 12:42:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 57.90, 2),
(281, '2026-11-12 13:09:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 116.90, 9),
(282, '2026-11-12 13:20:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 124.90, 9),
(283, '2026-11-12 13:28:00', 2, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-41911', 'Yape', 109.90, NULL),
(284, '2026-11-12 14:03:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 29.90, 2),
(285, '2026-11-12 15:17:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 75.90, 2),
(286, '2026-11-12 16:59:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 28.90, 9),
(287, '2026-11-12 17:20:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-99033', 'Plin', 69.90, NULL),
(288, '2026-11-12 17:26:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 58.90, 2),
(289, '2026-11-12 18:12:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 152.90, 2),
(290, '2026-11-12 18:48:00', 1, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-78861', 'Yape', 59.90, NULL),
(291, '2026-11-12 18:50:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 108.90, 2),
(292, '2026-11-12 19:48:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-70432', 'Yape', 31.90, NULL),
(293, '2026-11-12 20:02:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 136.90, 1),
(294, '2026-11-12 20:13:00', 1, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-33835', 'Tarjeta', 104.90, NULL),
(295, '2026-11-12 20:30:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 116.90, 2),
(296, '2026-11-12 21:07:00', 2, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-38352', 'Tarjeta', 37.90, NULL),
(297, '2026-11-12 21:27:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 144.90, 1),
(298, '2026-11-12 21:33:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 91.90, 1),
(299, '2026-11-12 22:15:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 135.90, 1),
(300, '2026-11-12 22:40:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-35452', 'Plin', 26.90, NULL),
(301, '2026-11-12 22:49:00', 3, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-93315', 'Yape', 76.90, NULL),
(302, '2026-11-11 12:06:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 20.90, 2),
(303, '2026-11-11 12:07:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 131.90, 9),
(304, '2026-11-11 12:29:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-20677', 'Plin', 102.90, NULL),
(305, '2026-11-11 13:41:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-19362', 'Tarjeta', 73.90, NULL),
(306, '2026-11-11 13:47:00', 2, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-43762', 'Yape', 85.90, NULL),
(307, '2026-11-11 14:02:00', 2, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-82272', 'Plin', 99.90, NULL),
(308, '2026-11-11 14:48:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 114.90, 9),
(309, '2026-11-11 15:06:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 115.90, 1),
(310, '2026-11-11 16:41:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 145.90, 2),
(311, '2026-11-11 17:18:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 149.90, 9),
(312, '2026-11-11 17:35:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 73.90, 1),
(313, '2026-11-11 17:57:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 80.90, 9),
(314, '2026-11-11 18:31:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 97.90, 9),
(315, '2026-11-11 19:05:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 84.90, 2),
(316, '2026-11-11 19:23:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 112.90, 2),
(317, '2026-11-11 19:36:00', 3, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-21152', 'Plin', 96.90, NULL),
(318, '2026-11-11 20:41:00', 2, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-75793', 'Tarjeta', 83.90, NULL),
(319, '2026-11-11 21:29:00', 1, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-59157', 'Yape', 91.90, NULL),
(320, '2026-11-11 21:32:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 45.90, 1),
(321, '2026-11-11 21:52:00', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-96803', 'Tarjeta', 99.90, NULL),
(322, '2026-11-11 22:08:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 32.90, 9),
(323, '2026-11-11 22:31:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 107.90, 1),
(324, '2026-11-11 22:36:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 146.90, 2),
(325, '2026-11-28 12:14:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-50733', 'Yape', 44.90, NULL),
(326, '2026-11-28 12:31:00', 3, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-71910', 'Plin', 102.90, NULL),
(327, '2026-11-28 12:52:00', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-32751', 'Tarjeta', 110.90, NULL),
(328, '2026-11-28 13:07:00', 2, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-66311', 'Tarjeta', 72.90, NULL),
(329, '2026-11-28 13:34:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 51.90, 9),
(330, '2026-11-28 13:39:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 148.90, 2),
(331, '2026-11-28 14:15:00', 1, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-62683', 'Yape', 84.90, NULL),
(332, '2026-11-28 14:47:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 154.90, 9),
(333, '2026-11-28 16:09:00', 2, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-76113', 'Yape', 80.90, NULL),
(334, '2026-11-28 16:36:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 134.90, 1),
(335, '2026-11-28 16:56:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 33.90, 1),
(336, '2026-11-28 17:03:00', 1, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-22745', 'Yape', 41.90, NULL),
(337, '2026-11-28 17:08:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 160.90, 2),
(338, '2026-11-28 17:21:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 152.90, 2),
(339, '2026-11-28 18:08:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-11723', 'Tarjeta', 29.90, NULL),
(340, '2026-11-28 18:16:00', 3, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-85614', 'Yape', 96.90, NULL),
(341, '2026-11-28 18:54:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-80578', 'Yape', 27.90, NULL),
(342, '2026-11-28 19:49:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 140.90, 1),
(343, '2026-11-28 20:29:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 135.90, 1),
(344, '2026-11-28 20:37:00', 3, 'reserva_consumo', 91, 'Carlos Mendoza Castro', 'Mesa #4', 'Tarjeta', 286.90, 9),
(345, '2026-11-28 21:36:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 83.90, 9),
(346, '2026-11-28 21:49:00', 1, 'reserva_consumo', 90, 'Juan Carlos Pérez', 'Mesa #1', 'Plin', 193.90, 1),
(347, '2026-11-28 22:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 36.90, 1),
(348, '2026-11-28 22:45:00', 3, 'reserva_consumo', 92, 'Juan Carlos Pérez', 'Mesa #6', 'Plin', 428.90, 9),
(349, '2026-11-10 12:18:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 79.90, 2),
(350, '2026-11-10 12:35:00', 1, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-69178', 'Plin', 36.90, NULL),
(351, '2026-11-10 12:37:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 51.90, 2),
(352, '2026-11-10 13:02:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 97.90, 1),
(353, '2026-11-10 13:06:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-52034', 'Tarjeta', 59.90, NULL),
(354, '2026-11-10 13:21:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-42112', 'Plin', 29.90, NULL),
(355, '2026-11-10 14:01:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 107.90, 2),
(356, '2026-11-10 15:07:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 91.90, 9),
(357, '2026-11-10 15:43:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 111.90, 9),
(358, '2026-11-10 16:08:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 97.90, 1),
(359, '2026-11-10 16:16:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 96.90, 1),
(360, '2026-11-10 16:29:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 86.90, 9),
(361, '2026-11-10 16:47:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 142.90, 2),
(362, '2026-11-10 17:19:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 94.90, 2),
(363, '2026-11-10 17:30:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 121.90, 9),
(364, '2026-11-10 17:56:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 43.90, 1),
(365, '2026-11-10 18:05:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-25462', 'Plin', 43.90, NULL),
(366, '2026-11-10 19:27:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 30.90, 2),
(367, '2026-11-10 20:30:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 130.90, 9),
(368, '2026-11-10 21:00:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-74287', 'Plin', 41.90, NULL),
(369, '2026-11-10 21:14:00', 2, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-25258', 'Tarjeta', 99.90, NULL),
(370, '2026-11-10 21:20:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 94.90, 9),
(371, '2026-11-10 22:29:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-43844', 'Tarjeta', 65.90, NULL),
(372, '2026-11-10 22:45:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 103.90, 9),
(373, '2026-11-09 12:49:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 112.90, 1),
(374, '2026-11-09 13:26:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-18721', 'Plin', 64.90, NULL),
(375, '2026-11-09 13:57:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 124.90, 2),
(376, '2026-11-09 14:02:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 147.90, 2),
(377, '2026-11-09 15:04:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 136.90, 2),
(378, '2026-11-09 15:34:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 61.90, 2),
(379, '2026-11-09 15:50:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 99.90, 9),
(380, '2026-11-09 16:27:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-77238', 'Yape', 82.90, NULL),
(381, '2026-11-09 16:59:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 62.90, 9),
(382, '2026-11-09 17:29:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 65.90, 2),
(383, '2026-11-09 18:21:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 150.90, 1),
(384, '2026-11-09 18:44:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 91.90, 9),
(385, '2026-11-09 19:09:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 23.90, 2),
(386, '2026-11-09 19:15:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 113.90, 9),
(387, '2026-11-09 19:20:00', 1, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-99923', 'Yape', 82.90, NULL),
(388, '2026-11-09 20:27:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-57552', 'Tarjeta', 81.90, NULL),
(389, '2026-11-09 21:30:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 121.90, 9),
(390, '2026-11-09 22:07:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 75.90, 1),
(391, '2026-11-09 22:12:00', 1, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-25124', 'Yape', 105.90, NULL),
(392, '2026-11-09 22:24:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 143.90, 1),
(393, '2026-11-09 22:43:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 124.90, 2),
(394, '2026-11-08 12:02:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 130.90, 9),
(395, '2026-11-08 12:32:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 101.90, 2),
(396, '2026-11-08 12:52:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-16818', 'Plin', 59.90, NULL),
(397, '2026-11-08 13:16:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-96077', 'Plin', 90.90, NULL),
(398, '2026-11-08 14:12:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 92.90, 2),
(399, '2026-11-08 14:17:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-56945', 'Plin', 100.90, NULL),
(400, '2026-11-08 16:26:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-35899', 'Yape', 38.90, NULL),
(401, '2026-11-08 16:27:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 29.90, 9),
(402, '2026-11-08 17:20:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-10639', 'Tarjeta', 49.90, NULL),
(403, '2026-11-08 17:20:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-11361', 'Plin', 89.90, NULL),
(404, '2026-11-08 17:27:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 54.90, 2),
(405, '2026-11-08 18:06:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 64.90, 9),
(406, '2026-11-08 18:37:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 158.90, 1),
(407, '2026-11-08 19:51:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-54648', 'Tarjeta', 107.90, NULL),
(408, '2026-11-08 21:05:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 107.90, 9),
(409, '2026-11-08 21:27:00', 1, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-28580', 'Plin', 30.90, NULL),
(410, '2026-11-08 21:50:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 155.90, 1),
(411, '2026-11-08 22:03:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 154.90, 1),
(412, '2026-11-08 22:10:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 148.90, 2),
(413, '2026-11-08 22:32:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 56.90, 1),
(414, '2026-11-08 22:40:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 49.90, 9),
(415, '2026-11-07 12:05:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 36.90, 9),
(416, '2026-11-07 12:23:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 81.90, 9),
(417, '2026-11-07 13:10:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 23.90, 9),
(418, '2026-11-07 13:38:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 79.90, 2),
(419, '2026-11-07 13:45:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 157.90, 1),
(420, '2026-11-07 14:55:00', 2, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-98268', 'Tarjeta', 59.90, NULL),
(421, '2026-11-07 15:18:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 88.90, 1),
(422, '2026-11-07 15:36:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-88491', 'Tarjeta', 33.90, NULL),
(423, '2026-11-07 15:40:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 157.90, 1),
(424, '2026-11-07 15:40:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-17276', 'Plin', 101.90, NULL),
(425, '2026-11-07 15:51:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 53.90, 2),
(426, '2026-11-07 16:38:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 147.90, 9),
(427, '2026-11-07 16:41:00', 3, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-60336', 'Yape', 59.90, NULL),
(428, '2026-11-07 16:43:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-29521', 'Tarjeta', 116.90, NULL),
(429, '2026-11-07 17:49:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 90.90, 1),
(430, '2026-11-07 17:53:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 107.90, 2),
(431, '2026-11-07 18:17:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 132.90, 9),
(432, '2026-11-07 19:15:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 114.90, 2),
(433, '2026-11-07 19:44:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 39.90, 2),
(434, '2026-11-07 20:23:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 102.90, 9),
(435, '2026-11-07 20:35:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-91418', 'Tarjeta', 75.90, NULL),
(436, '2026-11-07 20:47:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 123.90, 9),
(437, '2026-11-07 21:08:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 70.90, 1),
(438, '2026-11-07 21:33:00', 2, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-85926', 'Yape', 36.90, NULL),
(439, '2026-11-07 22:39:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 87.90, 1),
(440, '2026-11-06 12:47:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 90.90, 1),
(441, '2026-11-06 12:59:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 104.90, 9),
(442, '2026-11-06 13:13:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-37183', 'Yape', 59.90, NULL),
(443, '2026-11-06 13:34:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 137.90, 2),
(444, '2026-11-06 14:11:00', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-35324', 'Plin', 29.90, NULL),
(445, '2026-11-06 14:46:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 149.90, 9),
(446, '2026-11-06 14:57:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 152.90, 2),
(447, '2026-11-06 15:30:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-49185', 'Tarjeta', 79.90, NULL),
(448, '2026-11-06 15:32:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 34.90, 9),
(449, '2026-11-06 15:46:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 125.90, 9),
(450, '2026-11-06 16:44:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 62.90, 9),
(451, '2026-11-06 18:11:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 96.90, 2),
(452, '2026-11-06 18:47:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 114.90, 2),
(453, '2026-11-06 19:18:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 75.90, 2),
(454, '2026-11-06 20:53:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-70295', 'Yape', 99.90, NULL),
(455, '2026-11-06 21:07:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 107.90, 1),
(456, '2026-11-06 21:14:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 128.90, 9),
(457, '2026-11-06 21:22:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-72073', 'Yape', 111.90, NULL),
(458, '2026-11-06 21:24:00', 1, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-48926', 'Plin', 74.90, NULL);
INSERT INTO `venta` (`idventa`, `fecha`, `idsede`, `tipo`, `idreserva`, `cliente`, `detalle`, `metodopago`, `monto`, `idtrabajador`) VALUES
(459, '2026-11-06 21:40:00', 2, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-25835', 'Tarjeta', 45.90, NULL),
(460, '2026-11-06 21:48:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 156.90, 1),
(461, '2026-11-06 22:29:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 156.90, 2),
(462, '2026-11-05 12:28:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 133.90, 9),
(463, '2026-11-05 13:47:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 156.90, 2),
(464, '2026-11-05 14:36:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 30.90, 2),
(465, '2026-11-05 14:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 34.90, 1),
(466, '2026-11-05 15:59:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 158.90, 1),
(467, '2026-11-05 16:02:00', 3, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-65528', 'Yape', 48.90, NULL),
(468, '2026-11-05 16:22:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 140.90, 9),
(469, '2026-11-05 16:41:00', 1, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-58446', 'Tarjeta', 46.90, NULL),
(470, '2026-11-05 17:40:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 138.90, 9),
(471, '2026-11-05 17:42:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 32.90, 9),
(472, '2026-11-05 18:01:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 23.90, 1),
(473, '2026-11-05 18:17:00', 3, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-24462', 'Yape', 72.90, NULL),
(474, '2026-11-05 18:17:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-69915', 'Tarjeta', 82.90, NULL),
(475, '2026-11-05 19:45:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 88.90, 2),
(476, '2026-11-05 19:46:00', 1, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-77539', 'Yape', 40.90, NULL),
(477, '2026-11-05 20:08:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 131.90, 1),
(478, '2026-11-05 20:19:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 88.90, 2),
(479, '2026-11-05 21:25:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 38.90, 1),
(480, '2026-11-05 21:46:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 134.90, 2),
(481, '2026-11-05 21:48:00', 2, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-54055', 'Tarjeta', 40.90, NULL),
(482, '2026-11-05 22:40:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-26605', 'Tarjeta', 98.90, NULL),
(483, '2026-11-05 22:47:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 28.90, 2),
(484, '2026-11-04 12:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 53.90, 9),
(485, '2026-11-04 12:05:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 48.90, 2),
(486, '2026-11-04 13:18:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-68389', 'Yape', 46.90, NULL),
(487, '2026-11-04 13:54:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 132.90, 1),
(488, '2026-11-04 14:42:00', 1, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-84862', 'Tarjeta', 35.90, NULL),
(489, '2026-11-04 15:56:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 135.90, 1),
(490, '2026-11-04 16:09:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 100.90, 1),
(491, '2026-11-04 16:37:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 42.90, 1),
(492, '2026-11-04 18:25:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 67.90, 2),
(493, '2026-11-04 18:37:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 138.90, 2),
(494, '2026-11-04 18:40:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 108.90, 9),
(495, '2026-11-04 19:04:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-94785', 'Tarjeta', 111.90, NULL),
(496, '2026-11-04 19:49:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-79138', 'Yape', 62.90, NULL),
(497, '2026-11-04 20:08:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 76.90, 9),
(498, '2026-11-04 20:29:00', 1, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-63864', 'Tarjeta', 56.90, NULL),
(499, '2026-11-04 20:51:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 54.90, 9),
(500, '2026-11-04 21:05:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 114.90, 1),
(501, '2026-11-04 21:10:00', 3, 'pedido_recojo', NULL, 'Pedro Salinas', 'Pedido BF-76933', 'Tarjeta', 65.90, NULL),
(502, '2026-11-04 22:28:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 135.90, 1),
(503, '2026-11-04 22:51:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-35896', 'Tarjeta', 111.90, NULL),
(504, '2026-11-04 22:53:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 30.90, 1),
(505, '2026-11-04 22:57:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-72547', 'Yape', 116.90, NULL),
(506, '2026-11-03 12:02:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-61602', 'Yape', 119.90, NULL),
(507, '2026-11-03 12:06:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 154.90, 9),
(508, '2026-11-03 12:39:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 91.90, 1),
(509, '2026-11-03 13:39:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 123.90, 2),
(510, '2026-11-03 14:41:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 131.90, 9),
(511, '2026-11-03 14:58:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 40.90, 2),
(512, '2026-11-03 15:12:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 135.90, 1),
(513, '2026-11-03 15:24:00', 1, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-40105', 'Yape', 80.90, NULL),
(514, '2026-11-03 16:17:00', 3, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-49695', 'Plin', 100.90, NULL),
(515, '2026-11-03 16:34:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 85.90, 2),
(516, '2026-11-03 16:44:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 120.90, 9),
(517, '2026-11-03 17:15:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 95.90, 9),
(518, '2026-11-03 18:03:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 40.90, 9),
(519, '2026-11-03 18:37:00', 2, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-51039', 'Yape', 69.90, NULL),
(520, '2026-11-03 19:04:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 97.90, 2),
(521, '2026-11-03 20:59:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-56736', 'Yape', 103.90, NULL),
(522, '2026-11-03 21:04:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 30.90, 1),
(523, '2026-11-03 21:11:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 134.90, 2),
(524, '2026-11-03 21:54:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 68.90, 9),
(525, '2026-11-03 22:11:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 112.90, 1),
(526, '2026-11-03 22:52:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 22.90, 2),
(527, '2026-11-02 12:06:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 73.90, 9),
(528, '2026-11-02 12:34:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 40.90, 9),
(529, '2026-11-02 12:36:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 56.90, 1),
(530, '2026-11-02 13:05:00', 3, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-92486', 'Plin', 112.90, NULL),
(531, '2026-11-02 13:29:00', 3, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-20969', 'Yape', 115.90, NULL),
(532, '2026-11-02 14:38:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 82.90, 1),
(533, '2026-11-02 15:02:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-15401', 'Yape', 25.90, NULL),
(534, '2026-11-02 15:19:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 139.90, 9),
(535, '2026-11-02 15:23:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 153.90, 1),
(536, '2026-11-02 16:10:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 96.90, 9),
(537, '2026-11-02 16:17:00', 1, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-36245', 'Tarjeta', 103.90, NULL),
(538, '2026-11-02 17:01:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 55.90, 1),
(539, '2026-11-02 17:40:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 146.90, 1),
(540, '2026-11-02 18:20:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 57.90, 2),
(541, '2026-11-02 18:47:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 78.90, 9),
(542, '2026-11-02 18:48:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-61364', 'Tarjeta', 109.90, NULL),
(543, '2026-11-02 18:52:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 85.90, 1),
(544, '2026-11-02 19:55:00', 3, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-68355', 'Tarjeta', 35.90, NULL),
(545, '2026-11-02 20:19:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 134.90, 2),
(546, '2026-11-02 20:29:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-50140', 'Yape', 55.90, NULL),
(547, '2026-11-02 20:31:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 81.90, 1),
(548, '2026-11-02 21:04:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 30.90, 2),
(549, '2026-11-02 21:10:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-13535', 'Yape', 71.90, NULL),
(550, '2026-11-02 21:13:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 107.90, 9),
(551, '2026-11-02 21:30:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 39.90, 2),
(552, '2026-11-02 21:31:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 77.90, 2),
(553, '2026-11-02 22:54:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 97.90, 9),
(554, '2026-11-01 12:10:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 44.90, 2),
(555, '2026-11-01 12:19:00', 3, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-69239', 'Yape', 77.90, NULL),
(556, '2026-11-01 12:28:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 149.90, 2),
(557, '2026-11-01 12:42:00', 3, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-25640', 'Tarjeta', 118.90, NULL),
(558, '2026-11-01 12:46:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 139.90, 9),
(559, '2026-11-01 13:33:00', 1, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-82059', 'Yape', 43.90, NULL),
(560, '2026-11-01 13:51:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 79.90, 9),
(561, '2026-11-01 14:30:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 110.90, 2),
(562, '2026-11-01 14:32:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 82.90, 9),
(563, '2026-11-01 14:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 61.90, 1),
(564, '2026-11-01 14:51:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 159.90, 2),
(565, '2026-11-01 15:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 90.90, 1),
(566, '2026-11-01 16:04:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 94.90, 1),
(567, '2026-11-01 16:30:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 55.90, 9),
(568, '2026-11-01 16:57:00', 2, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-33184', 'Yape', 49.90, NULL),
(569, '2026-11-01 17:03:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 158.90, 2),
(570, '2026-11-01 17:08:00', 2, 'pedido_recojo', NULL, 'Luis Torres', 'Pedido BF-76418', 'Yape', 54.90, NULL),
(571, '2026-11-01 19:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 32.90, 9),
(572, '2026-11-01 19:18:00', 3, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-98644', 'Plin', 70.90, NULL),
(573, '2026-11-01 19:41:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 59.90, 2),
(574, '2026-11-01 20:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 111.90, 9),
(575, '2026-11-01 20:07:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 139.90, 1),
(576, '2026-11-01 20:16:00', 2, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-41119', 'Plin', 60.90, NULL),
(577, '2026-11-01 20:30:00', 2, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-76823', 'Yape', 27.90, NULL),
(578, '2026-11-01 20:46:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 138.90, 1),
(579, '2026-11-01 21:27:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-99611', 'Yape', 89.90, NULL),
(580, '2026-11-01 21:46:00', 1, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-20269', 'Tarjeta', 62.90, NULL),
(581, '2026-11-01 21:52:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 138.90, 2),
(582, '2026-11-01 22:13:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 92.90, 1),
(583, '2026-11-01 22:18:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 75.90, 1),
(584, '2026-11-27 12:02:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-13186', 'Tarjeta', 70.90, NULL),
(585, '2026-11-27 12:25:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-19345', 'Tarjeta', 78.90, NULL),
(586, '2026-11-27 12:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 54.90, 1),
(587, '2026-11-27 13:35:00', 3, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-74218', 'Plin', 25.90, NULL),
(588, '2026-11-27 13:40:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 56.90, 1),
(589, '2026-11-27 13:43:00', 2, 'pedido_recojo', NULL, 'Fernando Rojas', 'Pedido BF-71955', 'Tarjeta', 83.90, NULL),
(590, '2026-11-27 13:46:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-88077', 'Tarjeta', 44.90, NULL),
(591, '2026-11-27 14:18:00', 1, 'reserva_consumo', 88, 'Carla Ríos', 'Mesa #4', 'Tarjeta', 145.90, 1),
(592, '2026-11-27 14:40:00', 3, 'reserva_consumo', 89, 'Carlos Mendoza Castro', 'Mesa #4', 'Tarjeta', 143.90, 9),
(593, '2026-11-27 15:04:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 49.90, 1),
(594, '2026-11-27 15:41:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 132.90, 9),
(595, '2026-11-27 15:42:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 108.90, 2),
(596, '2026-11-27 16:48:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 117.90, 1),
(597, '2026-11-27 18:14:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-27823', 'Yape', 113.90, NULL),
(598, '2026-11-27 18:41:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 115.90, 9),
(599, '2026-11-27 19:01:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 43.90, 2),
(600, '2026-11-27 19:14:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 31.90, 1),
(601, '2026-11-27 19:41:00', 2, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-43897', 'Tarjeta', 38.90, NULL),
(602, '2026-11-27 19:46:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 145.90, 2),
(603, '2026-11-27 20:13:00', 3, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-88364', 'Yape', 80.90, NULL),
(604, '2026-11-27 20:16:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 20.90, 9),
(605, '2026-11-27 21:26:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 19.90, 2),
(606, '2026-11-27 21:33:00', 1, 'reserva_consumo', 87, 'Carla Ríos', 'Mesa #2', 'Plin', 107.90, 1),
(607, '2026-11-27 21:50:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 153.90, 2),
(608, '2026-11-27 22:06:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 46.90, 2),
(609, '2026-11-27 22:33:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 144.90, 1),
(610, '2026-11-27 22:35:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 94.90, 9),
(611, '2026-11-27 22:38:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 60.90, 1),
(612, '2026-11-27 22:45:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 57.90, 2),
(613, '2026-11-26 12:17:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 100.90, 9),
(614, '2026-11-26 12:27:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 65.90, 1),
(615, '2026-11-26 14:09:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 129.90, 1),
(616, '2026-11-26 14:10:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-11307', 'Tarjeta', 94.90, NULL),
(617, '2026-11-26 14:16:00', 1, 'retencion_noshow', 81, 'Diego Chávez', 'Reserva RES-00081', 'Plin', 60.00, 1),
(618, '2026-11-26 15:21:00', 3, 'reserva_consumo', 85, 'María Rodríguez Silva', 'Mesa #4', 'Efectivo', 155.90, 9),
(619, '2026-11-26 16:20:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 90.90, 2),
(620, '2026-11-26 18:01:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 125.90, 9),
(621, '2026-11-26 18:59:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 157.90, 9),
(622, '2026-11-26 19:00:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 57.90, 2),
(623, '2026-11-26 19:20:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 19.90, 2),
(624, '2026-11-26 19:25:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 118.90, 1),
(625, '2026-11-26 19:49:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-43353', 'Yape', 69.90, NULL),
(626, '2026-11-26 20:08:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 145.90, 9),
(627, '2026-11-26 20:13:00', 3, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-25237', 'Yape', 75.90, NULL),
(628, '2026-11-26 20:56:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Efectivo', 105.90, 2),
(629, '2026-11-26 21:17:00', 1, 'reserva_consumo', 82, 'Gabriela Flores', 'Mesa #6', 'Plin', 350.90, 1),
(630, '2026-11-26 21:19:00', 1, 'reserva_consumo', 79, 'Carmen Vega', 'Mesa #1', 'Plin', 130.90, 1),
(631, '2026-11-26 21:42:00', 1, 'reserva_consumo', 80, 'Carlos Mendoza Castro', 'Mesa #4', 'Efectivo', 169.90, 1),
(632, '2026-11-26 21:47:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 142.90, 1),
(633, '2026-11-26 22:03:00', 3, 'reserva_consumo', 84, 'Ricardo Mendoza', 'Mesa #3', 'Tarjeta', 136.90, 9),
(634, '2026-11-26 22:12:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 19.90, 9),
(635, '2026-11-26 22:23:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 143.90, 1),
(636, '2026-11-26 22:32:00', 3, 'reserva_consumo', 86, 'Gabriela Flores', 'Mesa #6', 'Yape', 596.90, 9),
(637, '2026-11-26 22:44:00', 2, 'reserva_consumo', 83, 'Fernando Rojas', 'Mesa #3', 'Plin', 198.90, 2),
(638, '2026-11-25 12:01:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 36.90, 1),
(639, '2026-11-25 12:26:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 129.90, 9),
(640, '2026-11-25 13:04:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 52.90, 1),
(641, '2026-11-25 13:56:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Plin', 98.90, 9),
(642, '2026-11-25 15:27:00', 1, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-18283', 'Tarjeta', 87.90, NULL),
(643, '2026-11-25 15:27:00', 3, 'pedido_recojo', NULL, 'Carmen Vega', 'Pedido BF-45847', 'Tarjeta', 51.90, NULL),
(644, '2026-11-25 16:03:00', 3, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-52825', 'Plin', 116.90, NULL),
(645, '2026-11-25 16:13:00', 2, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-89803', 'Yape', 79.90, NULL),
(646, '2026-11-25 16:26:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 67.90, 9),
(647, '2026-11-25 16:38:00', 2, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-76027', 'Tarjeta', 101.90, NULL),
(648, '2026-11-25 16:57:00', 1, 'retencion_cancelacion', 72, 'María Rodríguez Silva', 'Reserva RES-00072', 'Tarjeta', 60.00, 1),
(649, '2026-11-25 17:00:00', 2, 'pedido_recojo', NULL, 'María Rodríguez Silva', 'Pedido BF-23710', 'Yape', 100.90, NULL),
(650, '2026-11-25 17:56:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 132.90, 9),
(651, '2026-11-25 18:11:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 148.90, 1),
(652, '2026-11-25 18:12:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 75.90, 2),
(653, '2026-11-25 18:15:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 83.90, 1),
(654, '2026-11-25 18:21:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 142.90, 9),
(655, '2026-11-25 18:27:00', 1, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-41167', 'Yape', 118.90, NULL),
(656, '2026-11-25 18:32:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 130.90, 2),
(657, '2026-11-25 18:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 48.90, 1),
(658, '2026-11-25 19:22:00', 2, 'pedido_recojo', NULL, 'Sofía Castillo', 'Pedido BF-78872', 'Yape', 40.90, NULL),
(659, '2026-11-25 20:05:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 89.90, 1),
(660, '2026-11-25 20:26:00', 3, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-95037', 'Tarjeta', 64.90, NULL),
(661, '2026-11-25 21:06:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 87.90, 9),
(662, '2026-11-25 21:11:00', 3, 'reserva_consumo', 76, 'Miguel Ángel Ríos', 'Mesa #2', 'Yape', 170.90, 9),
(663, '2026-11-25 21:16:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Plin', 154.90, 9),
(664, '2026-11-25 21:20:00', 1, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-51696', 'Plin', 94.90, NULL),
(665, '2026-11-25 21:28:00', 3, 'reserva_consumo', 78, 'María Rodríguez Silva', 'Mesa #6', 'Tarjeta', 588.90, 9),
(666, '2026-11-25 21:29:00', 2, 'reserva_consumo', 73, 'Andrés Quispe', 'Mesa #3', 'Yape', 208.90, 2),
(667, '2026-11-25 21:49:00', 3, 'reserva_consumo', 75, 'Valeria Núñez', 'Mesa #1', 'Tarjeta', 91.90, 9),
(668, '2026-11-25 21:50:00', 1, 'reserva_consumo', 71, 'Carlos Mendoza Castro', 'Mesa #3', 'Efectivo', 163.90, 1),
(669, '2026-11-25 22:29:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 36.90, 2),
(670, '2026-11-25 22:37:00', 2, 'reserva_consumo', 74, 'Luis Torres', 'Mesa #5', 'Yape', 372.90, 2),
(671, '2026-11-25 22:59:00', 1, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-65913', 'Plin', 91.90, NULL),
(672, '2026-11-24 13:23:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 28.90, 9),
(673, '2026-11-24 13:25:00', 1, 'reserva_consumo', 66, 'Carmen Vega', 'Mesa #5', 'Tarjeta', 312.90, 1),
(674, '2026-11-24 13:35:00', 1, 'reserva_consumo', 65, 'Juan Carlos Pérez', 'Mesa #4', 'Yape', 125.90, 1),
(675, '2026-11-24 13:45:00', 3, 'reserva_consumo', 69, 'Patricia León', 'Mesa #3', 'Efectivo', 306.90, 9),
(676, '2026-11-24 13:46:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 74.90, 1),
(677, '2026-11-24 13:47:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 124.90, 9),
(678, '2026-11-24 14:15:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 34.90, 1),
(679, '2026-11-24 14:50:00', 1, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-80714', 'Tarjeta', 84.90, NULL),
(680, '2026-11-24 15:02:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 124.90, 2),
(681, '2026-11-24 15:02:00', 2, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-24556', 'Plin', 84.90, NULL),
(682, '2026-11-24 15:15:00', 2, 'reserva_consumo', 67, 'Diego Chávez', 'Mesa #1', 'Efectivo', 226.90, 2),
(683, '2026-11-24 15:51:00', 3, 'reembolso', 77, 'Carlos Mendoza Castro', 'Reserva RES-00077', 'Tarjeta', 25.00, 9),
(684, '2026-11-24 16:49:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 150.90, 1),
(685, '2026-11-24 17:15:00', 3, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-29414', 'Yape', 26.90, NULL),
(686, '2026-11-24 17:29:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 58.90, 2),
(687, '2026-11-24 17:41:00', 2, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-85035', 'Tarjeta', 72.90, NULL),
(688, '2026-11-24 17:42:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 51.90, 9),
(689, '2026-11-24 17:54:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 56.90, 2),
(690, '2026-11-24 18:05:00', 2, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-79565', 'Tarjeta', 109.90, NULL),
(691, '2026-11-24 19:16:00', 1, 'retencion_noshow', 63, 'Miguel Ángel Ríos', 'Reserva RES-00063', 'Yape', 25.00, 1),
(692, '2026-11-24 19:29:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 25.90, 1),
(693, '2026-11-24 20:00:00', 2, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-20172', 'Tarjeta', 29.90, NULL),
(694, '2026-11-24 20:05:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 104.90, 2),
(695, '2026-11-24 20:07:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 54.90, 2),
(696, '2026-11-24 20:18:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 92.90, 1),
(697, '2026-11-24 20:34:00', 3, 'reserva_consumo', 68, 'Carla Ríos', 'Mesa #1', 'Efectivo', 178.90, 9),
(698, '2026-11-24 20:44:00', 1, 'reserva_consumo', 64, 'Carla Ríos', 'Mesa #2', 'Yape', 302.90, 1),
(699, '2026-11-24 21:38:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 125.90, 9),
(700, '2026-11-24 22:21:00', 3, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-33679', 'Tarjeta', 31.90, NULL),
(701, '2026-11-24 22:25:00', 3, 'reserva_consumo', 70, 'Miguel Ángel Ríos', 'Mesa #4', 'Plin', 125.90, 9),
(702, '2026-11-23 12:57:00', 2, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-65699', 'Tarjeta', 86.90, NULL),
(703, '2026-11-23 12:59:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 67.90, 2),
(704, '2026-11-23 13:13:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 142.90, 1),
(705, '2026-11-23 13:16:00', 3, 'retencion_noshow', 61, 'Rosa Huamán', 'Reserva RES-00061', 'Plin', 60.00, 9),
(706, '2026-11-23 13:22:00', 1, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-53160', 'Tarjeta', 60.90, NULL),
(707, '2026-11-23 13:31:00', 3, 'reserva_consumo', 62, 'Carla Ríos', 'Mesa #6', 'Yape', 555.90, 9),
(708, '2026-11-23 13:32:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 81.90, 2),
(709, '2026-11-23 13:46:00', 3, 'retencion_noshow', 60, 'Diego Chávez', 'Reserva RES-00060', 'Yape', 50.00, 9),
(710, '2026-11-23 14:59:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 30.90, 9),
(711, '2026-11-23 15:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Yape', 28.90, 9),
(712, '2026-11-23 15:31:00', 1, 'reserva_consumo', 59, 'Juan Carlos Pérez', 'Mesa #6', 'Plin', 485.90, 1),
(713, '2026-11-23 16:20:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 119.90, 9),
(714, '2026-11-23 16:52:00', 1, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-71042', 'Plin', 108.90, NULL),
(715, '2026-11-23 17:04:00', 3, 'pedido_recojo', NULL, 'Valeria Núñez', 'Pedido BF-91753', 'Yape', 45.90, NULL),
(716, '2026-11-23 17:38:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Efectivo', 122.90, 1),
(717, '2026-11-23 18:19:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Tarjeta', 59.90, 9),
(718, '2026-11-23 18:52:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 63.90, 2),
(719, '2026-11-23 19:05:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 89.90, 2),
(720, '2026-11-23 20:07:00', 1, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-63626', 'Plin', 36.90, NULL),
(721, '2026-11-23 20:24:00', 2, 'pedido_recojo', NULL, 'Gabriela Flores', 'Pedido BF-82864', 'Plin', 50.90, NULL),
(722, '2026-11-23 20:38:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 87.90, 1),
(723, '2026-11-23 20:54:00', 3, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-60985', 'Yape', 26.90, NULL),
(724, '2026-11-23 21:23:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-98014', 'Yape', 50.90, NULL),
(725, '2026-11-23 21:45:00', 3, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-14349', 'Tarjeta', 116.90, NULL),
(726, '2026-11-22 12:03:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Tarjeta', 83.90, 2),
(727, '2026-11-22 13:00:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Yape', 123.90, 9),
(728, '2026-11-22 13:10:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 95.90, 1),
(729, '2026-11-22 13:21:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Plin', 52.90, 1),
(730, '2026-11-22 13:22:00', 3, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-54155', 'Tarjeta', 26.90, NULL),
(731, '2026-11-22 13:25:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Efectivo', 31.90, 1),
(732, '2026-11-22 13:30:00', 3, 'reserva_consumo', 58, 'Andrés Quispe', 'Mesa #4', 'Tarjeta', 139.90, 9),
(733, '2026-11-22 13:31:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Plin', 126.90, 9),
(734, '2026-11-22 14:39:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 94.90, 9),
(735, '2026-11-22 14:41:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Yape', 76.90, 2),
(736, '2026-11-22 15:04:00', 2, 'reserva_consumo', 55, 'María Rodríguez Silva', 'Mesa #3', 'Yape', 145.90, 2),
(737, '2026-11-22 15:13:00', 1, 'pedido_recojo', NULL, 'Patricia León', 'Pedido BF-78624', 'Tarjeta', 93.90, NULL),
(738, '2026-11-22 15:34:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-83515', 'Yape', 114.90, NULL),
(739, '2026-11-22 15:48:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Tarjeta', 117.90, 2),
(740, '2026-11-22 16:04:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #5', 'Plin', 73.90, 1),
(741, '2026-11-22 16:22:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #3', 'Efectivo', 36.90, 2),
(742, '2026-11-22 16:32:00', 2, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-92481', 'Plin', 87.90, NULL),
(743, '2026-11-22 17:02:00', 3, 'pedido_recojo', NULL, 'Andrés Quispe', 'Pedido BF-68567', 'Yape', 34.90, NULL),
(744, '2026-11-22 18:15:00', 1, 'pedido_recojo', NULL, 'Carlos Mendoza Castro', 'Pedido BF-20710', 'Yape', 68.90, NULL),
(745, '2026-11-22 19:31:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 74.90, 1),
(746, '2026-11-22 19:50:00', 2, 'pedido_recojo', NULL, 'Jorge Ramos', 'Pedido BF-94129', 'Yape', 41.90, NULL),
(747, '2026-11-22 20:16:00', 2, 'retencion_noshow', 56, 'Andrés Quispe', 'Reserva RES-00056', 'Plin', 40.00, 2),
(748, '2026-11-22 20:52:00', 3, 'pedido_recojo', NULL, 'Diego Chávez', 'Pedido BF-39523', 'Yape', 76.90, NULL),
(749, '2026-11-22 21:01:00', 3, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-19344', 'Plin', 73.90, NULL),
(750, '2026-11-22 21:33:00', 1, 'pedido_recojo', NULL, 'Rosa Huamán', 'Pedido BF-39335', 'Plin', 90.90, NULL),
(751, '2026-11-22 21:53:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 144.90, 2),
(752, '2026-11-22 22:17:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Tarjeta', 123.90, 1),
(753, '2026-11-22 22:20:00', 1, 'reserva_consumo', 54, 'Juan Carlos Pérez', 'Mesa #5', 'Yape', 444.90, 1),
(754, '2026-11-22 22:35:00', 3, 'reserva_consumo', 57, 'Carla Ríos', 'Mesa #1', 'Efectivo', 262.90, 9),
(755, '2026-11-22 22:35:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #6', 'Yape', 52.90, 1),
(756, '2026-11-21 12:53:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-70255', 'Yape', 86.90, NULL),
(757, '2026-11-21 12:54:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Yape', 109.90, 1),
(758, '2026-11-21 13:04:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Efectivo', 36.90, 2),
(759, '2026-11-21 14:16:00', 2, 'pedido_recojo', NULL, 'Juan Carlos Pérez', 'Pedido BF-49046', 'Tarjeta', 112.90, NULL),
(760, '2026-11-21 14:36:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Efectivo', 96.90, 2),
(761, '2026-11-21 14:55:00', 3, 'reserva_consumo', 51, 'Diego Chávez', 'Mesa #2', 'Tarjeta', 109.90, 9),
(762, '2026-11-21 15:16:00', 3, 'reserva_consumo', 52, 'Juan Carlos Pérez', 'Mesa #4', 'Tarjeta', 73.90, 9),
(763, '2026-11-21 16:26:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Yape', 101.90, 9),
(764, '2026-11-21 16:44:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 79.90, 1),
(765, '2026-11-21 17:19:00', 2, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 155.90, 2),
(766, '2026-11-21 18:35:00', 1, 'pedido_recojo', NULL, 'Ricardo Mendoza', 'Pedido BF-64673', 'Plin', 47.90, NULL),
(767, '2026-11-21 19:26:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 106.90, 9),
(768, '2026-11-21 20:09:00', 3, 'pedido_recojo', NULL, 'Carla Ríos', 'Pedido BF-94254', 'Plin', 39.90, NULL),
(769, '2026-11-21 20:12:00', 2, 'pedido_recojo', NULL, 'Miguel Ángel Ríos', 'Pedido BF-39019', 'Tarjeta', 31.90, NULL),
(770, '2026-11-21 20:25:00', 2, 'pedido_recojo', NULL, 'Ana Lucía Paredes', 'Pedido BF-60689', 'Tarjeta', 112.90, NULL),
(771, '2026-11-21 21:25:00', 1, 'reserva_consumo', 47, 'Juan Carlos Pérez', 'Mesa #5', 'Efectivo', 331.90, 1),
(772, '2026-11-21 21:43:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 145.90, 1),
(773, '2026-11-21 21:44:00', 2, 'reserva_consumo', 48, 'María Rodríguez Silva', 'Mesa #1', 'Yape', 151.90, 2),
(774, '2026-11-21 21:56:00', 2, 'reserva_consumo', 49, 'Juan Carlos Pérez', 'Mesa #3', 'Plin', 91.90, 2),
(775, '2026-11-21 22:06:00', 1, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #1', 'Tarjeta', 85.90, 1),
(776, '2026-11-21 22:17:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #4', 'Tarjeta', 73.90, 9),
(777, '2026-11-21 22:32:00', 2, 'reserva_consumo', 50, 'Andrés Quispe', 'Mesa #4', 'Tarjeta', 66.90, 2),
(778, '2026-11-21 22:38:00', 3, 'reserva_consumo', 53, 'Carlos Mendoza Castro', 'Mesa #5', 'Plin', 330.90, 9),
(779, '2026-11-21 22:50:00', 3, 'venta_directa', NULL, 'Cliente presencial', 'Mesa #2', 'Plin', 96.90, 9),
(780, '2026-11-30 21:32:04', 1, 'retencion_noshow', 102, 'María Rodríguez Silva', 'Reserva RES-00102', 'Yape', 25.00, NULL),
(781, '2026-11-30 21:32:04', 1, 'retencion_noshow', 103, 'Juan Carlos Pérez', 'Reserva RES-00103', 'Yape', 50.00, NULL),
(782, '2026-11-30 21:32:04', 1, 'retencion_noshow', 104, 'Andrés Quispe', 'Reserva RES-00104', 'Plin', 100.00, 1),
(783, '2026-11-30 21:32:04', 2, 'retencion_noshow', 105, 'María Rodríguez Silva', 'Reserva RES-00105', 'Tarjeta', 60.00, NULL),
(784, '2026-11-30 21:32:04', 3, 'retencion_noshow', 106, 'Carla Ríos', 'Reserva RES-00106', 'Yape', 25.00, NULL),
(785, '2026-11-30 21:32:04', 3, 'retencion_noshow', 107, 'Diego Chávez', 'Reserva RES-00107', 'Yape', 100.00, 9),
(786, '2026-11-30 21:33:22', 1, 'reembolso', 167, 'asdww', 'Reserva RES-00167', 'Yape', 40.00, 9),
(787, '2026-11-30 21:41:22', 1, 'retencion_noshow', 169, 'asdww', 'Reserva RES-00169', 'Yape', 25.00, 9),
(788, '2026-12-01 00:29:42', 3, 'pedido_recojo', NULL, 'Admin General', 'Pedido BF-10788 · recoge 18:30 · DNI 40123456', 'Yape', 24.90, NULL),
(789, '2026-12-01 00:38:01', 1, 'reembolso', 170, 'hola2', 'Reserva RES-00170', 'Yape', 60.00, 9),
(790, '2026-12-01 00:48:59', 3, 'pedido_recojo', NULL, 'hola2', 'Pedido BF-10790 · recoge 14:00 · DNI 12312342', 'Plin', 71.80, NULL),
(791, '2026-12-01 00:58:31', 3, 'pedido_recojo', NULL, 'Admin General', 'Pedido BF-10791 · recoge 14:00 · DNI 40123456', 'Plin', 117.90, NULL);

ALTER TABLE `cliente`
  ADD PRIMARY KEY (`idcliente`),
  ADD UNIQUE KEY `uk_cli_dni` (`dni`),
  ADD UNIQUE KEY `uk_cli_telefono` (`telefono`),
  ADD UNIQUE KEY `uk_cli_correo` (`correo`),
  ADD UNIQUE KEY `uk_cli_login` (`usuario_login`),
  ADD KEY `fk_cliente_trab` (`usuario`);

ALTER TABLE `configuracion`
  ADD PRIMARY KEY (`clave`);


ALTER TABLE `mesa`
  ADD PRIMARY KEY (`idmesa`),
  ADD UNIQUE KEY `uk_mesa_sede_numero` (`idsede`,`numero`);


ALTER TABLE `mesa_bloqueo`
  ADD PRIMARY KEY (`idbloqueo`),
  ADD UNIQUE KEY `uk_bloqueo_mesa_fecha` (`idmesa`,`fecha`),
  ADD KEY `fk_bloqueo_trab` (`idtrabajador`);

ALTER TABLE `platos`
  ADD PRIMARY KEY (`idplato`),
  ADD UNIQUE KEY `uk_plato_nombre` (`nombreplato`);

ALTER TABLE `reserva`
  ADD PRIMARY KEY (`idreserva`),
  ADD UNIQUE KEY `uk_reserva_codigo` (`codigo`),
  ADD UNIQUE KEY `uk_reserva_mesa_dia` (`idmesa`,`fechareserva`,`activa`),
  ADD KEY `idx_reserva_fecha` (`fechareserva`),
  ADD KEY `fk_reserva_cliente` (`idcliente`),
  ADD KEY `fk_reserva_trab` (`idtrabajador`);

ALTER TABLE `sede`
  ADD PRIMARY KEY (`idsede`),
  ADD UNIQUE KEY `uk_sede_codigo` (`codigo`);

ALTER TABLE `tarifa`
  ADD PRIMARY KEY (`idtarifa`),
  ADD UNIQUE KEY `uk_tarifa_tope` (`tipomesa`,`personasmax`);

ALTER TABLE `trabajador`
  ADD PRIMARY KEY (`idtrabajador`),
  ADD UNIQUE KEY `uk_trab_dni` (`dni`),
  ADD UNIQUE KEY `uk_trab_correo` (`correo`),
  ADD UNIQUE KEY `uk_trab_usuario` (`usuario`),
  ADD KEY `fk_trab_sede` (`idsede`);

ALTER TABLE `venta`
  ADD PRIMARY KEY (`idventa`),
  ADD KEY `idx_venta_fecha` (`fecha`),
  ADD KEY `fk_venta_sede` (`idsede`),
  ADD KEY `fk_venta_reserva` (`idreserva`),
  ADD KEY `fk_venta_trab` (`idtrabajador`);

ALTER TABLE `cliente`
  MODIFY `idcliente` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

ALTER TABLE `mesa`
  MODIFY `idmesa` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

ALTER TABLE `mesa_bloqueo`
  MODIFY `idbloqueo` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

ALTER TABLE `platos`
  MODIFY `idplato` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

ALTER TABLE `reserva`
  MODIFY `idreserva` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=174;

ALTER TABLE `sede`
  MODIFY `idsede` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

ALTER TABLE `tarifa`
  MODIFY `idtarifa` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

ALTER TABLE `trabajador`
  MODIFY `idtrabajador` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

ALTER TABLE `venta`
  MODIFY `idventa` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=792;

ALTER TABLE `cliente`
  ADD CONSTRAINT `fk_cliente_trab` FOREIGN KEY (`usuario`) REFERENCES `trabajador` (`idtrabajador`) ON DELETE SET NULL;

ALTER TABLE `mesa`
  ADD CONSTRAINT `fk_mesa_sede` FOREIGN KEY (`idsede`) REFERENCES `sede` (`idsede`) ON UPDATE CASCADE;

ALTER TABLE `mesa_bloqueo`
  ADD CONSTRAINT `fk_bloqueo_mesa` FOREIGN KEY (`idmesa`) REFERENCES `mesa` (`idmesa`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_bloqueo_trab` FOREIGN KEY (`idtrabajador`) REFERENCES `trabajador` (`idtrabajador`) ON DELETE SET NULL;

ALTER TABLE `reserva`
  ADD CONSTRAINT `fk_reserva_cliente` FOREIGN KEY (`idcliente`) REFERENCES `cliente` (`idcliente`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_reserva_mesa` FOREIGN KEY (`idmesa`) REFERENCES `mesa` (`idmesa`),
  ADD CONSTRAINT `fk_reserva_trab` FOREIGN KEY (`idtrabajador`) REFERENCES `trabajador` (`idtrabajador`) ON DELETE SET NULL;

ALTER TABLE `trabajador`
  ADD CONSTRAINT `fk_trab_sede` FOREIGN KEY (`idsede`) REFERENCES `sede` (`idsede`) ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE `venta`
  ADD CONSTRAINT `fk_venta_reserva` FOREIGN KEY (`idreserva`) REFERENCES `reserva` (`idreserva`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_venta_sede` FOREIGN KEY (`idsede`) REFERENCES `sede` (`idsede`),
  ADD CONSTRAINT `fk_venta_trab` FOREIGN KEY (`idtrabajador`) REFERENCES `trabajador` (`idtrabajador`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

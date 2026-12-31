-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Dec 31, 2026 at 11:57 AM
-- Server version: 8.0.46
-- PHP Version: 8.3.31

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `ttbilling_woodcraft`
--

-- --------------------------------------------------------

--
-- Table structure for table `branches`
--

CREATE TABLE `branches` (
  `id` int NOT NULL,
  `name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `branch_code` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `order_prefix` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `city` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `address` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `phone` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `manager_name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `email` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `sort_order` int NOT NULL DEFAULT '0',
  `created_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `branches`
--

INSERT INTO `branches` (`id`, `name`, `branch_code`, `order_prefix`, `city`, `address`, `phone`, `manager_name`, `email`, `is_active`, `sort_order`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 'Main Branch', '', 'SUW', '', '', '', '', '', 1, 1, NULL, '2026-12-11 10:56:03', '2026-12-11 10:56:03');

-- --------------------------------------------------------

--
-- Table structure for table `customers`
--

CREATE TABLE `customers` (
  `id` int NOT NULL,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mobile` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `delivery_address` text COLLATE utf8mb4_unicode_ci,
  `created_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `customers`
--

INSERT INTO `customers` (`id`, `name`, `mobile`, `delivery_address`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 'Surexo Customer', '7603970435', '', 3, '2026-11-23 05:40:54', '2026-11-23 11:47:37'),
(3, 'thanvi', '0123456789', 'test', 3, '2026-11-23 10:02:14', '2026-12-10 06:59:48'),
(4, 'testing', '09080989089', '', 3, '2026-11-23 11:14:24', '2026-11-23 11:14:24'),
(6, 'hari', '8438164916', '', 3, '2026-11-24 06:47:18', '2026-11-24 06:47:18'),
(7, 'hari', '9843916916', '', 3, '2026-11-25 07:09:38', '2026-11-25 07:09:38'),
(8, 'vanitha', '8524842594', 'test', 3, '2026-11-26 05:05:04', '2026-12-29 12:13:43'),
(9, 'Karaikudi Arch (c/o Suresh Sir)', '9842100101', 'Karaikudi, Tamil Nadu', 1, '2026-12-01 09:06:53', '2026-12-01 09:06:53'),
(10, 'Ganesha Lakshmi Murugan Door', '9842100102', 'Pattukkottai, Tamil Nadu', 1, '2026-12-01 09:06:53', '2026-12-01 09:06:53'),
(11, 'Mr. Lavanya Mam', '9842100103', 'Pattukkottai, Tamil Nadu', 1, '2026-12-01 09:06:55', '2026-12-01 09:06:55'),
(12, 'Mr. Chinnasamy (Madurai)', '9842100104', 'Madurai, Tamil Nadu', 1, '2026-12-01 09:06:56', '2026-12-01 09:06:56'),
(13, 'Ramesh', '9876543210', '12, Anna Nagar, Madurai', 3, '2026-12-12 12:25:34', '2026-12-12 12:25:34'),
(14, 'திருமதி. திவ்யா', '9176259003', 'படப்பாக்கம்', 3, '2026-12-17 06:28:25', '2026-12-17 06:28:25'),
(15, 'Mrs.dhivya', '9776259003', 'marapakkam', 3, '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(16, 'suresh', '8838870139', 'Elumalai', 1, '2026-12-30 04:11:50', '2026-12-30 04:11:50');

-- --------------------------------------------------------

--
-- Table structure for table `customer_otps`
--

CREATE TABLE `customer_otps` (
  `id` int NOT NULL,
  `mobile` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `otp_code` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expires_at` datetime NOT NULL,
  `verified` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `customer_otps`
--

INSERT INTO `customer_otps` (`id`, `mobile`, `otp_code`, `expires_at`, `verified`, `created_at`) VALUES
(2, '7603970435', '737588', '2026-11-24 06:48:33', 1, '2026-11-24 06:43:33'),
(3, '7603970435', '784864', '2026-11-24 09:19:24', 1, '2026-11-24 09:14:24'),
(4, '7603970435', '549559', '2026-11-24 09:29:07', 1, '2026-11-24 09:24:07'),
(5, '7603970435', '536996', '2026-11-24 16:38:04', 1, '2026-11-24 16:33:04'),
(6, '7603970435', '932849', '2026-11-25 05:13:09', 1, '2026-11-25 05:08:09'),
(7, '7603970435', '869396', '2026-11-25 07:14:04', 1, '2026-11-25 07:09:04'),
(8, '7603970435', '854872', '2026-11-26 05:48:40', 1, '2026-11-26 05:43:40'),
(9, '7603970435', '419539', '2026-11-26 06:28:13', 1, '2026-11-26 06:23:13'),
(10, '7603970435', '125480', '2026-11-26 11:47:51', 1, '2026-11-26 11:42:51'),
(11, '8524842594', '470223', '2026-11-26 11:48:19', 1, '2026-11-26 11:43:19'),
(12, '7603970435', '765904', '2026-11-27 10:50:07', 1, '2026-11-27 10:45:07'),
(13, '8524842594', '570579', '2026-11-27 10:51:04', 1, '2026-11-27 10:46:04'),
(14, '7603970435', '236991', '2026-11-27 11:05:14', 1, '2026-11-27 11:00:14'),
(15, '8524842594', '881377', '2026-11-27 11:05:35', 1, '2026-11-27 11:00:35'),
(16, '7603970435', '217648', '2026-11-27 11:59:43', 1, '2026-11-27 11:54:43'),
(17, '8524842594', '593819', '2026-11-27 11:59:55', 1, '2026-11-27 11:54:55'),
(18, '8524842594', '539017', '2026-11-27 12:26:08', 1, '2026-11-27 12:21:08'),
(19, '7603970435', '332174', '2026-11-27 12:27:35', 1, '2026-11-27 12:22:35'),
(20, '8524842594', '493630', '2026-11-30 08:53:57', 1, '2026-11-30 08:48:57'),
(21, '7603970435', '184919', '2026-11-30 08:54:25', 1, '2026-11-30 08:49:25'),
(22, '7603970435', '555918', '2026-12-01 16:02:56', 1, '2026-12-01 10:27:56'),
(23, '8524842594', '361162', '2026-12-01 16:20:44', 1, '2026-12-01 10:45:44'),
(24, '7603970435', '967571', '2026-12-07 14:00:32', 1, '2026-12-07 08:25:32'),
(25, '8524842594', '559499', '2026-12-07 14:33:48', 1, '2026-12-07 08:58:48'),
(26, '8524842594', '494292', '2026-12-07 16:30:53', 1, '2026-12-07 10:55:53'),
(27, '9876543210', '904538', '2026-12-12 18:06:08', 1, '2026-12-12 12:31:08'),
(28, '9876543210', '857275', '2026-12-15 18:06:03', 1, '2026-12-15 12:31:03'),
(29, '9876543210', '747422', '2026-12-15 18:11:28', 1, '2026-12-15 12:36:28'),
(30, '9176259003', '304357', '2026-12-17 12:12:12', 1, '2026-12-17 06:37:12'),
(31, '9176259003', '783259', '2026-12-17 12:38:08', 1, '2026-12-17 07:03:08'),
(32, '7603970435', '885483', '2026-12-22 10:22:54', 1, '2026-12-22 04:47:54'),
(33, '8524842594', '661484', '2026-12-22 10:23:20', 1, '2026-12-22 04:48:20');

-- --------------------------------------------------------

--
-- Table structure for table `design_catalog`
--

CREATE TABLE `design_catalog` (
  `id` int NOT NULL,
  `title` varchar(180) COLLATE utf8mb4_unicode_ci NOT NULL,
  `category` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Door',
  `carving_style` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `wood_species` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Burma Teak',
  `base_price` decimal(12,2) NOT NULL DEFAULT '0.00',
  `image_url` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `additional_images` text COLLATE utf8mb4_unicode_ci,
  `tags` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `is_trending` tinyint(1) NOT NULL DEFAULT '0',
  `is_archived` tinyint(1) NOT NULL DEFAULT '0',
  `created_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `design_catalog`
--

INSERT INTO `design_catalog` (`id`, `title`, `category`, `carving_style`, `wood_species`, `base_price`, `image_url`, `additional_images`, `tags`, `description`, `is_trending`, `is_archived`, `created_by`, `created_at`, `updated_at`) VALUES
(15, 'Premium Teak Wood Door Design 12 (Floral Sunburst)', 'Door', '3D Floral & Sunburst Medallion Carved Shutter', 'Burma Teak', 44000.00, '/uploads/catalog/st-product-23-teak-door-design-12.jpg', '[]', 'suresh timbers,floral,sunburst,carved door,single leaf', 'Crafted with premium teak wood and refined detailing, this door design enhances the elegance and value of modern and traditional homes alike. Highlights: • Premium quality seasoned teakwood • Strong and durableconstruction • Natural finish with richtexture • Suitable for main entranceuse • Long-lastingperformance', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(16, 'Premium Teak Wood Door Design 10 (Heritage Panel)', 'Door', 'Traditional Carved Rail & Brass Ring Panel Door', 'Burma Teak', 36000.00, '/uploads/catalog/st-product-22-teak-door-design-10.jpg', '[]', 'suresh timbers,heritage,panel door,single leaf,teak', 'Crafted with premium teak wood and refined detailing, this door design enhances the elegance and value of modern and traditional homes alike. Highlights: • Premium quality seasoned teakwood • Strong and durableconstruction • Natural finish with richtexture • Suitable for main entranceuse • Long-lastingperformance', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(17, 'Premium Teak Wood Door Design 1 (Brass Medallion Double)', 'Door', 'Chettinad Brass Studded 8-Medallion Double Door', 'Burma Teak', 48000.00, '/uploads/catalog/st-product-21-teak-door-design-1.jpg', '[]', 'suresh timbers,chettinad,brass studs,double leaf,main door', 'Crafted with premium teak wood and refined detailing, this door design enhances the elegance and value of modern and traditional homes alike. Highlights: • Premium quality seasoned teakwood • Strong and durableconstruction • Natural finish with richtexture • Suitable for main entranceuse • Long-lastingperformance', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(18, 'Traditional South Indian Teak Wood Main Door', 'Door', 'South Indian Pillar Frame & Double Shutter Heritage', 'Burma Teak', 68000.00, '/uploads/catalog/st-product-20-south-indian-main-door.jpg', '[]', 'suresh timbers,south indian,heritage,double door,pillars,tamil', 'Inspired by classic South Indian architecture, this solid teak wood main door blends tradition, strength, and cultural elegance. Highlights: Inspired by South Indian architectural style; Solid teak wood frame & shutter; Strong joints for long-term stability; Classic traditional finish; Perfect for heritage-style homes;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(19, 'Grand Royal Carved Teak Wood Entrance Door', 'Door', 'Heavy-Duty Royal Hand-Carved Frame & Brass Relief', 'Burma Teak', 64000.00, '/uploads/catalog/st-product-19-grand-royal-entrance-door.jpg', '[]', 'suresh timbers,grand royal,carved,main entrance,teak', 'This premium entrance door features deep handcrafted carvings that reflect royal craftsmanship and elevate the overall identity of your home. Highlights: Heavy-duty premium teak wood; Royal hand-carved detailing; Moisture-controlled seasoned wood; Long life with natural finish; Ideal for luxury main entrances;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(20, 'Classic Premium Teak Wood Single Door Design', 'Door', 'Minimalist Teak Frame with Brass Peacock Accent', 'Burma Teak', 38000.00, '/uploads/catalog/st-product-18-classic-single-door.jpg', '[]', 'suresh timbers,single door,classic,teak,peacock', 'A clean and elegant teak wood door crafted for homeowners who prefer simplicity, strength, and long-lasting natural beauty. Highlights: Solid teak wood construction; Minimal and elegant door design; Smooth natural wood texture; Suitable for modern & traditional homes; Low maintenance and durable;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(21, 'Royal Heritage Handcrafted Teak Wood Main Entrance Door', 'Door', 'Raja Nilai Pillars & Handcrafted Temple Crown', 'Burma Teak', 75000.00, '/uploads/catalog/st-product-17-royal-heritage-main-door.jpg', '[]', 'suresh timbers,royal heritage,raja nilai,main entrance,25 year warranty', 'Designed with rich traditional carvings, this royal teak wood main door creates a powerful first impression and adds timeless elegance to premium homes. Highlights: Premium grade seasoned teak wood; Deep handcrafted traditional carvings; Rich natural polish with long-lasting finish; High strength & dimensional stability; 25 years written warranty;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(22, 'Suresh Timbers Select Grade Teak Wood Frame (Peacock Brass)', 'Wood Frames', 'Peacock Brass Motif & Moulded Teak Nilai', 'Burma Teak', 42000.00, '/uploads/catalog/st-product-16-wood-frame-1.jpg', '[]', 'suresh timbers,wood frame,nilai,peacock,brass,teak', 'Premium quality teak wood known for durability and beautiful grain. Highlights: Moisture: 15-19%; Grade: Select Grade;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(23, 'Suresh Timbers Carved Royal Nilai & Brass Border Door', 'Wood Frames', 'Deep Carved Teak Nilai with Greek-Key Brass Panel', 'Burma Teak', 56000.00, '/uploads/catalog/st-product-16-wood-frame-2.jpg', '[]', 'suresh timbers,wood frame,nilai,royal,brass border,teak', 'Premium quality teak wood known for durability and beautiful grain. Highlights: Moisture: 15-19%; Grade: Select Grade;', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(24, 'Suresh Timbers A-Grade Burma Teak Hardwood', 'Hard Wood', 'Seasoned Raw Burma Teak Timber (12-15% Moisture)', 'Burma Teak', 28000.00, '/uploads/catalog/st-product-15-burma-teak.jpg', '[]', 'suresh timbers,burma teak,hardwood,raw timber,a-grade', 'Premium quality teak wood known for durability and beautiful grain. Highlights: Moisture: 12-15%; Grade: A Grade;', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(25, 'Suresh Timbers Main Door & Nilai #001', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-001.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #1 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(26, 'Suresh Timbers Main Door & Nilai #002', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-002.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #2 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(27, 'Suresh Timbers Main Door & Nilai #003', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-003.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #3 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(28, 'Suresh Timbers Main Door & Nilai #004', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-004.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #4 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(29, 'Suresh Timbers Main Door & Nilai #005', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-005.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #5 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(30, 'Suresh Timbers Main Door & Nilai #006', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-006.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #6 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(31, 'Suresh Timbers Main Door & Nilai #007', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-007.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #7 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(32, 'Suresh Timbers Pooja Door Catalogue #008', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-008.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #8 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(33, 'Suresh Timbers Main Door & Nilai #009', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-009.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #9 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(34, 'Suresh Timbers Pooja Door Catalogue #010', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-010.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #10 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(35, 'Suresh Timbers Main Door & Nilai #011', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-011.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #11 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(36, 'Suresh Timbers Main Door & Nilai #012', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-012.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #12 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(37, 'Suresh Timbers Main Door & Nilai #013', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-013.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #13 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(38, 'Suresh Timbers Main Door & Nilai #014', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-014.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #14 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(39, 'Suresh Timbers Main Door & Nilai #015', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-015.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #15 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(40, 'Suresh Timbers Main Door & Nilai #016', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-016.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #16 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(41, 'Suresh Timbers Main Door & Nilai #017', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-017.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #17 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(42, 'Suresh Timbers Main Door & Nilai #018', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-018.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #18 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(43, 'Suresh Timbers Main Door & Nilai #019', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-019.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #19 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(44, 'Suresh Timbers Main Door & Nilai #020', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-020.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #20 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(45, 'Suresh Timbers Premium Nilai Frame #021', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-021.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #21 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(46, 'Suresh Timbers Pooja Door Catalogue #022', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-022.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #22 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(47, 'Suresh Timbers Premium Nilai Frame #023', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-023.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #23 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(48, 'Suresh Timbers Premium Nilai Frame #024', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-024.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #24 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(49, 'Suresh Timbers Main Door & Nilai #025', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-025.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #25 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(50, 'Suresh Timbers Main Door & Nilai #026', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-026.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #26 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(51, 'Suresh Timbers Premium Nilai Frame #027', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-027.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #27 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(52, 'Suresh Timbers Premium Nilai Frame #028', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-028.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #28 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(53, 'Suresh Timbers Premium Nilai Frame #029', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-029.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #29 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(54, 'Suresh Timbers Premium Nilai Frame #030', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-030.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #30 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(55, 'Suresh Timbers Main Door & Nilai #031', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-031.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #31 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(56, 'Suresh Timbers Main Door & Nilai #032', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-032.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #32 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(57, 'Suresh Timbers Pooja Door Catalogue #033', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-033.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #33 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(58, 'Suresh Timbers Pooja Door Catalogue #034', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-034.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #34 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(59, 'Suresh Timbers Pooja Door Catalogue #035', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-035.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #35 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(60, 'Suresh Timbers Main Door & Nilai #036', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-036.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #36 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(61, 'Suresh Timbers Pooja Door Catalogue #037', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-037.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #37 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(62, 'Suresh Timbers Main Door & Nilai #038', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-038.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #38 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(63, 'Suresh Timbers Pooja Door Catalogue #039', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-039.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #39 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(64, 'Suresh Timbers Main Door & Nilai #040', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-040.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #40 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(65, 'Suresh Timbers Main Door & Nilai #041', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-041.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #41 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(66, 'Suresh Timbers Main Door & Nilai #042', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-042.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #42 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(67, 'Suresh Timbers Main Door & Nilai #043', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-043.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #43 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:54', '2026-11-24 09:08:08'),
(68, 'Suresh Timbers Main Door & Nilai #044', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-044.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #44 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(69, 'Suresh Timbers Pooja Door Catalogue #045', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-045.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #45 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(70, 'Suresh Timbers Main Door & Nilai #046', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-046.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #46 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(71, 'Suresh Timbers Pooja Door Catalogue #047', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-047.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #47 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(72, 'Suresh Timbers Main Door & Nilai #048', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-048.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #48 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(73, 'Suresh Timbers Pooja Door Catalogue #049', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-049.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #49 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-25 11:38:32'),
(74, 'Suresh Timbers Pooja Door Catalogue #050', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-050.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #50 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(75, 'Suresh Timbers Main Door & Nilai #051', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-051.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #51 — handcrafted teak wood main entrance door with nilai frame.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-25 11:38:21'),
(76, 'Suresh Timbers Main Door & Nilai #052', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-052.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #52 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(77, 'Suresh Timbers Pooja Door Catalogue #053', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-053.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #53 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(78, 'Suresh Timbers Pooja Door Catalogue #054', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-054.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #54 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(79, 'Suresh Timbers Premium Nilai Frame #055', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-055.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #55 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(80, 'Suresh Timbers Pooja Door Catalogue #056', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-056.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #56 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(81, 'Suresh Timbers Main Door & Nilai #057', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-057.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #57 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(82, 'Suresh Timbers Main Door & Nilai #058', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-058.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #58 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(83, 'Suresh Timbers Pooja Door Catalogue #059', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-059.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #59 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(84, 'Suresh Timbers Main Door & Nilai #060', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-060.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #60 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(85, 'Suresh Timbers Main Door & Nilai #061', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-061.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #61 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(86, 'Suresh Timbers Main Door & Nilai #062', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-062.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #62 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(87, 'Suresh Timbers Main Door & Nilai #063', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-063.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #63 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(88, 'Suresh Timbers Main Door & Nilai #064', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-064.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #64 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(89, 'Suresh Timbers Main Door & Nilai #065', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-065.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #65 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(90, 'Suresh Timbers Main Door & Nilai #066', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-066.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #66 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(91, 'Suresh Timbers Main Door & Nilai #067', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-067.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #67 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(92, 'Suresh Timbers Main Door & Nilai #068', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-068.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #68 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:08'),
(93, 'Suresh Timbers Main Door & Nilai #069', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-069.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #69 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(94, 'Suresh Timbers Main Door & Nilai #070', 'Door', 'Grand Carved Main Entrance Door & Nilai Frame', 'Burma Teak', 52000.00, '/uploads/catalog/st-catalogue-070.jpg', '[]', 'suresh timbers,main door,nilai,entrance,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #70 — handcrafted teak wood main entrance door with nilai frame.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(95, 'Suresh Timbers Carved Teak Door #071', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-071.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #71 — solid seasoned teak wood door shutter.', 1, 1, NULL, '2026-11-24 08:41:55', '2026-11-25 11:37:51'),
(96, 'Suresh Timbers Pooja Door Catalogue #072', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-072.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #72 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(97, 'Suresh Timbers Carved Teak Door #073', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-073.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #73 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(98, 'Suresh Timbers Carved Teak Door #074', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-074.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #74 — solid seasoned teak wood door shutter.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(99, 'Suresh Timbers Carved Teak Door #075', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-075.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #75 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(100, 'Suresh Timbers Carved Teak Door #076', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-076.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #76 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(101, 'Suresh Timbers Carved Teak Door #077', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-077.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #77 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(102, 'Suresh Timbers Carved Teak Door #078', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-078.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #78 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(103, 'Suresh Timbers Carved Teak Door #079', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-079.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #79 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(104, 'Suresh Timbers Carved Teak Door #080', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-080.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #80 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(105, 'Suresh Timbers Carved Teak Door #081', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-081.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #81 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(106, 'Suresh Timbers Pooja Door Catalogue #082', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-082.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #82 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(107, 'Suresh Timbers Pooja Door Catalogue #083', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-083.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #83 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(108, 'Suresh Timbers Carved Teak Door #084', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-084.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #84 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(109, 'Suresh Timbers Carved Teak Door #085', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-085.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #85 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(110, 'Suresh Timbers Carved Teak Door #086', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-086.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #86 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(111, 'Suresh Timbers Carved Teak Door #087', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-087.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #87 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(112, 'Suresh Timbers Carved Teak Door #088', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-088.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #88 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(113, 'Suresh Timbers Carved Teak Door #089', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-089.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #89 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(114, 'Suresh Timbers Pooja Door Catalogue #090', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-090.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #90 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(115, 'Suresh Timbers Carved Teak Door #091', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-091.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #91 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(116, 'Suresh Timbers Pooja Door Catalogue #092', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-092.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #92 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(117, 'Suresh Timbers Carved Teak Door #093', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-093.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #93 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(118, 'Suresh Timbers Carved Teak Door #094', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-094.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #94 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(119, 'Suresh Timbers Carved Teak Door #095', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-095.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #95 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(120, 'Suresh Timbers Carved Teak Door #096', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-096.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #96 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(121, 'Suresh Timbers Carved Teak Door #097', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-097.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #97 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(122, 'Suresh Timbers Carved Teak Door #098', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-098.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #98 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(123, 'Suresh Timbers Carved Teak Door #099', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-099.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #99 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(124, 'Suresh Timbers Carved Teak Door #100', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-100.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #100 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(125, 'Suresh Timbers Carved Teak Door #101', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-101.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #101 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(126, 'Suresh Timbers Pooja Door Catalogue #102', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-102.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #102 — handcrafted seasoned teak Pooja door.', 1, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(127, 'Suresh Timbers Carved Teak Door #103', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-103.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #103 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(128, 'Suresh Timbers Carved Teak Door #104', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-104.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #104 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(129, 'Suresh Timbers Carved Teak Door #105', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-105.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #105 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(130, 'Suresh Timbers Carved Teak Door #106', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-106.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #106 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(131, 'Suresh Timbers Carved Teak Door #107', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-107.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #107 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(132, 'Suresh Timbers Pooja Door Catalogue #108', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-108.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #108 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(133, 'Suresh Timbers Carved Teak Door #109', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-109.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #109 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09');
INSERT INTO `design_catalog` (`id`, `title`, `category`, `carving_style`, `wood_species`, `base_price`, `image_url`, `additional_images`, `tags`, `description`, `is_trending`, `is_archived`, `created_by`, `created_at`, `updated_at`) VALUES
(134, 'Suresh Timbers Pooja Door Catalogue #110', 'Door', 'Traditional Temple Carving & Brass Pooja Work', 'Burma Teak', 38000.00, '/uploads/catalog/st-catalogue-110.jpg', '[]', 'suresh timbers,pooja door,temple,catalogue,teak', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #110 — handcrafted seasoned teak Pooja door.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(135, 'Suresh Timbers Carved Teak Door #111', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-111.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #111 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(136, 'Suresh Timbers Carved Teak Door #112', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-112.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #112 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(137, 'Suresh Timbers Carved Teak Door #113', 'Door', 'Master-Crafted Teak Wood Door Shutter', 'Burma Teak', 35000.00, '/uploads/catalog/st-catalogue-113.jpg', '[]', 'suresh timbers,teak door,carved shutter,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #113 — solid seasoned teak wood door shutter.', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(138, 'Suresh Timbers Premium Nilai Frame #114', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-114.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #114 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(139, 'Suresh Timbers Premium Nilai Frame #115', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-115.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #115 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(140, 'Suresh Timbers Premium Nilai Frame #116', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-116.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #116 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09'),
(141, 'Suresh Timbers Premium Nilai Frame #117', 'Wood Frames', 'Hand-Carved Teak Door Frame (Nilai)', 'Burma Teak', 32000.00, '/uploads/catalog/st-catalogue-117.jpg', '[]', 'suresh timbers,nilai,door frame,teak,catalogue', 'Official Suresh Timbers Premium Nilai & Door Catalogue design #117 — precision-seasoned teak wood nilai (door frame).', 0, 0, NULL, '2026-11-24 08:41:55', '2026-11-24 09:08:09');

-- --------------------------------------------------------

--
-- Table structure for table `fcm_device_tokens`
--

CREATE TABLE `fcm_device_tokens` (
  `id` int NOT NULL,
  `recipient_type` enum('staff','customer') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'staff',
  `user_id` int DEFAULT NULL,
  `customer_id` int DEFAULT NULL,
  `role` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `app_id` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'staff_app',
  `platform` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'android',
  `device_name` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `fcm_token` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `last_seen_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `fcm_device_tokens`
--

INSERT INTO `fcm_device_tokens` (`id`, `recipient_type`, `user_id`, `customer_id`, `role`, `app_id`, `platform`, `device_name`, `fcm_token`, `is_active`, `last_seen_at`, `created_at`) VALUES
(1, 'staff', 3, NULL, 'sales', 'staff_app', 'android', NULL, 'ceX24SV-TjiTxrsyoHKwnq:APA91bHwIOxohOeu4fyoF52IMO_cU8R8R4H7v2v2p-UPWhhzRAwrRsEW46dOIe-MU1PnbNCNWoZ8Wor-CvNnirZte6lJ5n1jhOwCCrbzqb1WCp0W5Xgnptk', 0, '2026-12-29 18:30:04', '2026-12-18 04:30:31'),
(22, 'staff', 3, NULL, 'sales', 'staff_app', 'android', NULL, 'dNu4IDtJTkGQXtcYpsN-gk:APA91bE9kQHKJ8PdwJlZXMUvQVvE1s2GUBAKUTrwufwyDXTSrQgDLte37QgyFLdpknUK3Qcry5sJPkOubuC2gimbzlzEwJmUd0cj0gUspS7ziv94ysgxt2g', 1, '2026-12-30 04:03:34', '2026-12-25 07:13:51'),
(28, 'staff', 3, NULL, 'sales', 'staff_app', 'android', NULL, 'fnuMBR2hRYaBiuv7_FD4EC:APA91bF-v4LqXuuiPi7ZPUEpUxRhdSmngrQ6lxS1_UbFzHws1LF8xXVxCbtdPmrcQy0SpXSsuXNa45N30_koSEQtckSnmmo_fesEtmTeIIisdxFBVyt9HXY', 0, '2026-12-29 08:12:48', '2026-12-25 09:16:33');

-- --------------------------------------------------------

--
-- Table structure for table `master_settings`
--

CREATE TABLE `master_settings` (
  `id` int NOT NULL,
  `order_form_fields_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `select_masters_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `gemini_api_key` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `price_unlock_code` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '1234',
  `updated_by` int DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `firebase_service_account_json` longtext COLLATE utf8mb4_unicode_ci,
  `firebase_project_id` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `fcm_enabled` tinyint(1) NOT NULL DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `master_settings`
--

INSERT INTO `master_settings` (`id`, `order_form_fields_json`, `select_masters_json`, `gemini_api_key`, `price_unlock_code`, `updated_by`, `updated_at`, `firebase_service_account_json`, `firebase_project_id`, `fcm_enabled`) VALUES
(1, '[{\"field_key\":\"woodwork_category\",\"label\":\"Woodwork Type\",\"field_type\":\"select\",\"options_key\":\"categories\",\"options\":[],\"default_value\":\"Door\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":1},{\"field_key\":\"width_inches\",\"label\":\"Width (inches)\",\"field_type\":\"number\",\"options_key\":\"\",\"options\":[],\"default_value\":\"42\",\"placeholder\":\"e.g. 42\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":2},{\"field_key\":\"height_inches\",\"label\":\"Height (inches)\",\"field_type\":\"number\",\"options_key\":\"\",\"options\":[],\"default_value\":\"84\",\"placeholder\":\"e.g. 84\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":3},{\"field_key\":\"frame_section\",\"label\":\"Frame Section\",\"field_type\":\"select\",\"options_key\":\"frame_sections\",\"options\":[],\"default_value\":\"5 x 3.5 inch\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":4},{\"field_key\":\"door_thickness\",\"label\":\"Door Thickness\",\"field_type\":\"select\",\"options_key\":\"door_thicknesses\",\"options\":[],\"default_value\":\"1.75 inch (45mm)\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":5},{\"field_key\":\"leaf_type\",\"label\":\"Leaf Type\",\"field_type\":\"select\",\"options_key\":\"leaf_types\",\"options\":[],\"default_value\":\"Double Leaf\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":6},{\"field_key\":\"wood_species\",\"label\":\"Wood Species\",\"field_type\":\"select\",\"options_key\":\"wood_species\",\"options\":[],\"default_value\":\"Burma Teak\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":7},{\"field_key\":\"polish_shade\",\"label\":\"Color \\/ Polish Shade\",\"field_type\":\"select\",\"options_key\":\"polish_shades\",\"options\":[],\"default_value\":\"Natural Teak Matte\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":8},{\"field_key\":\"carving_pattern\",\"label\":\"Carving Pattern\",\"field_type\":\"text\",\"options_key\":\"\",\"options\":[],\"default_value\":\"Royal Lotus & Pillar Carving\",\"placeholder\":\"e.g. Chettinad Lotus \\/ Plain\",\"is_required\":false,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":9},{\"field_key\":\"hardware\",\"label\":\"Hardware & Cutouts\",\"field_type\":\"text\",\"options_key\":\"\",\"options\":[],\"default_value\":\"Antique Brass Handles & Mortise Lock\",\"placeholder\":\"Handles, locks, hinges...\",\"is_required\":false,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":10},{\"field_key\":\"quantity\",\"label\":\"Qty\",\"field_type\":\"number\",\"options_key\":\"\",\"options\":[],\"default_value\":\"1\",\"placeholder\":\"1\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":11},{\"field_key\":\"custom_notes\",\"label\":\"Custom \\/ Workshop Notes\",\"field_type\":\"textarea\",\"options_key\":\"\",\"options\":[],\"default_value\":\"\",\"placeholder\":\"Special notes for workshop...\",\"is_required\":false,\"is_active\":true,\"is_system\":true,\"scope\":\"job\",\"show_in_workshop\":true,\"sort_order\":12},{\"field_key\":\"priority\",\"label\":\"Priority\",\"field_type\":\"select\",\"options_key\":\"priorities\",\"options\":[],\"default_value\":\"Normal\",\"placeholder\":\"\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"order\",\"show_in_workshop\":true,\"sort_order\":13},{\"field_key\":\"production_place\",\"label\":\"Production Place (Optional)\",\"field_type\":\"text\",\"options_key\":\"production_places\",\"options\":[],\"default_value\":\"\",\"placeholder\":\"e.g. Workshop Bay 2 \\/ Timber Unit\",\"is_required\":false,\"is_active\":true,\"is_system\":true,\"scope\":\"order\",\"show_in_workshop\":true,\"sort_order\":14},{\"field_key\":\"branch_id\",\"label\":\"Branch & Order ID Prefix\",\"field_type\":\"select\",\"options_key\":\"branches\",\"options\":[],\"default_value\":\"Main Branch\",\"placeholder\":\"Select Branch\",\"is_required\":true,\"is_active\":true,\"is_system\":true,\"scope\":\"order\",\"show_in_workshop\":true,\"sort_order\":15}]', '{\"frame_sections\":[\"4 x 3 inch\",\"5 x 3 inch\",\"5 x 3.5 inch\",\"6 x 3.5 inch\",\"6 x 4 inch\"],\"door_thicknesses\":[\"1.25 inch (32mm)\",\"1.5 inch (38mm)\",\"1.75 inch (45mm)\",\"2 inch (50mm)\"],\"leaf_types\":[\"Single Leaf\",\"Double Leaf\"],\"wood_species\":[\"Burma Teak\",\"Ghana Teak\",\"Nilambur Teak\",\"Indian Rosewood\",\"Mahogany\",\"Sal Wood\",\"Vengai Wood\"],\"polish_shades\":[\"Natural Teak Matte\",\"Honey Gold Gloss\",\"Dark Walnut Satin\",\"Royal Rosewood Gloss\",\"Antique Heritage Finish\",\"Natural PU Clear\"],\"priorities\":[\"Normal\",\"High\",\"Urgent\"],\"production_places\":[]}', NULL, '1234', 1, '2026-12-30 07:19:27', NULL, NULL, 1);

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int NOT NULL,
  `user_id` int NOT NULL,
  `order_id` int NOT NULL,
  `process_s_no` tinyint DEFAULT NULL,
  `type` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(180) COLLATE utf8mb4_unicode_ci NOT NULL,
  `message` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `notify_for_date` date DEFAULT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `fcm_sent_at` datetime DEFAULT NULL,
  `fcm_status` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`id`, `user_id`, `order_id`, `process_s_no`, `type`, `title`, `message`, `notify_for_date`, `is_read`, `created_at`, `fcm_sent_at`, `fcm_status`) VALUES
(92365, 1, 1, NULL, 'order_created', 'New Order Placed: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) • 5 Jobs (7 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 04:39:36', NULL, 'no_tokens'),
(92366, 2, 1, NULL, 'order_created', 'New Order Placed: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) • 5 Jobs (7 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 04:39:36', NULL, 'no_tokens'),
(92367, 7, 1, NULL, 'order_created', 'New Order Placed: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) • 5 Jobs (7 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 04:39:36', NULL, 'no_tokens'),
(92368, 4, 1, NULL, 'order_assigned', 'New Job Assigned: SUW-2026-0001', 'Window (Nilambur Teak) • Target Delivery: 2027-01-01', '2027-01-01', 1, '2026-12-18 04:39:36', NULL, 'no_tokens'),
(92369, 1, 2, NULL, 'order_created', 'New Order Placed: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) • 3 Jobs (9 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 08:25:16', NULL, 'no_tokens'),
(92370, 2, 2, NULL, 'order_created', 'New Order Placed: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) • 3 Jobs (9 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 08:25:16', NULL, 'no_tokens'),
(92371, 7, 2, NULL, 'order_created', 'New Order Placed: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) • 3 Jobs (9 Nos) • Delivery: 2027-01-01 • Assigned: Production Team', '2026-12-18', 0, '2026-12-18 08:25:16', NULL, 'no_tokens'),
(92372, 4, 2, NULL, 'order_assigned', 'New Job Assigned: SUW-2026-0002', 'Door + Wood Frames + Hard Wood (Ghana Teak) • Target Delivery: 2027-01-01', '2027-01-01', 1, '2026-12-18 08:25:16', NULL, 'no_tokens'),
(92373, 1, 3, NULL, 'order_created', 'New Order Placed: SUW-2026-0003', 'vanitha • New (new) • Qty 5 • Delivery: 2027-01-12 • Assigned: Production Team', '2026-12-29', 0, '2026-12-29 05:16:33', NULL, 'no_tokens'),
(92374, 2, 3, NULL, 'order_created', 'New Order Placed: SUW-2026-0003', 'vanitha • New (new) • Qty 5 • Delivery: 2027-01-12 • Assigned: Production Team', '2026-12-29', 0, '2026-12-29 05:16:33', NULL, 'no_tokens'),
(92375, 7, 3, NULL, 'order_created', 'New Order Placed: SUW-2026-0003', 'vanitha • New (new) • Qty 5 • Delivery: 2027-01-12 • Assigned: Production Team', '2026-12-29', 0, '2026-12-29 05:16:33', NULL, 'no_tokens'),
(92376, 4, 3, NULL, 'order_assigned', 'New Job Assigned: SUW-2026-0003', 'New (new) • Target Delivery: 2027-01-12', '2027-01-12', 1, '2026-12-29 05:16:33', '2026-12-29 10:46:34', 'sent'),
(92377, 1, 4, NULL, 'order_created', 'New Order Placed: SUW-2026-0004', 'vanitha • othernew (othernew) • Qty 4 • Delivery: 2027-01-12 • Assigned: thaviproduction • Place: test', '2026-12-29', 0, '2026-12-29 12:13:43', NULL, 'no_tokens'),
(92378, 2, 4, NULL, 'order_created', 'New Order Placed: SUW-2026-0004', 'vanitha • othernew (othernew) • Qty 4 • Delivery: 2027-01-12 • Assigned: thaviproduction • Place: test', '2026-12-29', 0, '2026-12-29 12:13:43', NULL, 'no_tokens'),
(92379, 7, 4, NULL, 'order_created', 'New Order Placed: SUW-2026-0004', 'vanitha • othernew (othernew) • Qty 4 • Delivery: 2027-01-12 • Assigned: thaviproduction • Place: test', '2026-12-29', 0, '2026-12-29 12:13:43', NULL, 'no_tokens'),
(92380, 6, 4, NULL, 'order_assigned', 'New Job Assigned: SUW-2026-0004', 'othernew (othernew) • Target Delivery: 2027-01-12 • Place: test', '2027-01-12', 0, '2026-12-29 12:13:43', NULL, 'no_tokens'),
(92381, 1, 2, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:03', NULL, 'no_tokens'),
(92382, 2, 2, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:03', NULL, 'no_tokens'),
(92383, 7, 2, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:03', NULL, 'no_tokens'),
(92384, 3, 2, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0002', 'vanitha • Door + Wood Frames + Hard Wood (Ghana Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:03', NULL, 'failed'),
(92385, 4, 2, NULL, 'pre_delivery_2d', 'Reminder (in 2 days): Job SUW-2026-0002', 'Door + Wood Frames + Hard Wood (Ghana Teak) is at Stage 1/8 (Pending / New Job). Target Delivery: 2027-01-01', '2027-01-01', 0, '2026-12-29 18:30:04', '2026-12-30 00:00:04', 'sent'),
(92386, 1, 1, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:04', NULL, 'no_tokens'),
(92387, 2, 1, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:04', NULL, 'no_tokens'),
(92388, 7, 1, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:04', NULL, 'no_tokens'),
(92389, 3, 1, NULL, 'pre_delivery_2d', 'Delivery in 2 days: SUW-2026-0001', 'Mrs.dhivya • Window (Nilambur Teak) is not completed (Stage 1/8: Pending / New Job). Delivery: 2027-01-01 • Assigned: Production Team', '2027-01-01', 0, '2026-12-29 18:30:04', NULL, 'no_tokens'),
(92390, 4, 1, NULL, 'pre_delivery_2d', 'Reminder (in 2 days): Job SUW-2026-0001', 'Window (Nilambur Teak) is at Stage 1/8 (Pending / New Job). Target Delivery: 2027-01-01', '2027-01-01', 0, '2026-12-29 18:30:04', '2026-12-30 00:00:04', 'sent');

-- --------------------------------------------------------

--
-- Table structure for table `orders`
--

CREATE TABLE `orders` (
  `id` int NOT NULL,
  `job_id` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `branch_id` int DEFAULT NULL,
  `branch_name` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `customer_id` int NOT NULL,
  `sales_user_id` int DEFAULT NULL,
  `assigned_production_user_id` int DEFAULT NULL,
  `production_place` varchar(180) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `woodwork_category` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Door',
  `width_inches` decimal(8,2) NOT NULL DEFAULT '36.00',
  `height_inches` decimal(8,2) NOT NULL DEFAULT '84.00',
  `frame_section` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '5 x 3 inch',
  `door_thickness` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '1.75 inch (45mm)',
  `leaf_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Single Leaf',
  `wood_species` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Burma Teak',
  `carving_pattern` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `polish_shade` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Natural Teak Matte',
  `hardware` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `quantity` int NOT NULL DEFAULT '1',
  `job_count` int NOT NULL DEFAULT '1',
  `custom_notes` text COLLATE utf8mb4_unicode_ci,
  `workshop_notes` text COLLATE utf8mb4_unicode_ci,
  `custom_fields_json` longtext COLLATE utf8mb4_unicode_ci,
  `reference_design_ids` text COLLATE utf8mb4_unicode_ci,
  `reference_elements` text COLLATE utf8mb4_unicode_ci,
  `ai_output_image_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `job_sheet_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `total_cost` decimal(12,2) NOT NULL DEFAULT '0.00',
  `advance_amount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `balance_amount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `expected_delivery_date` date NOT NULL,
  `delivery_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `delivered_qty` int NOT NULL DEFAULT '0',
  `delivery_notes` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `delivery_updated_at` datetime DEFAULT NULL,
  `priority` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Normal',
  `current_stage` tinyint NOT NULL DEFAULT '1',
  `current_stage_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Pending / New Job',
  `is_dispatched` tinyint(1) NOT NULL DEFAULT '1',
  `has_blocker` tinyint(1) NOT NULL DEFAULT '0',
  `blocker_note` text COLLATE utf8mb4_unicode_ci,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `incharge_name` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `report_order_no` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `report_order_date` date DEFAULT NULL,
  `delivery_hold_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'none',
  `process_details_note` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `process_details_highlight` tinyint(1) NOT NULL DEFAULT '0'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `orders`
--

INSERT INTO `orders` (`id`, `job_id`, `branch_id`, `branch_name`, `customer_id`, `sales_user_id`, `assigned_production_user_id`, `production_place`, `woodwork_category`, `width_inches`, `height_inches`, `frame_section`, `door_thickness`, `leaf_type`, `wood_species`, `carving_pattern`, `polish_shade`, `hardware`, `quantity`, `job_count`, `custom_notes`, `workshop_notes`, `custom_fields_json`, `reference_design_ids`, `reference_elements`, `ai_output_image_url`, `job_sheet_url`, `total_cost`, `advance_amount`, `balance_amount`, `expected_delivery_date`, `delivery_status`, `delivered_qty`, `delivery_notes`, `delivery_updated_at`, `priority`, `current_stage`, `current_stage_name`, `is_dispatched`, `has_blocker`, `blocker_note`, `created_at`, `updated_at`, `incharge_name`, `report_order_no`, `report_order_date`, `delivery_hold_status`, `process_details_note`, `process_details_highlight`) VALUES
(1, 'SUW-2026-0001', 1, 'Main Branch', 15, 3, 4, NULL, 'Window', 72.00, 60.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 7, 5, '', '', '[{\"field_key\":\"paper_order_no\",\"label\":\"Paper Order No\",\"value\":\"CHRI-107\",\"show_in_workshop\":true}]', '[]', '[]', '', NULL, 0.00, 0.00, 0.00, '2027-01-01', 'pending', 0, NULL, NULL, 'Normal', 1, 'Pending / New Job', 1, 0, NULL, '2026-12-18 04:39:36', '2026-12-18 04:39:36', NULL, NULL, NULL, 'none', NULL, 0),
(2, 'SUW-2026-0002', 1, 'Main Branch', 8, 3, 4, NULL, 'Door + Wood Frames + Hard Wood', 70.00, 65.00, '5 x 3 inch', '1.75 inch (45mm)', '', 'Ghana Teak', '55', 'Honey Gold Gloss', '', 9, 3, '', '', '[{\"field_key\":\"paper_order_no\",\"label\":\"Paper Order No\",\"value\":\"tgg\",\"show_in_workshop\":true}]', '[17,15]', '[{\"design_id\":17,\"element\":\"Frame Style\"},{\"design_id\":15,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1797582189-6428.png', NULL, 15000.00, 5000.00, 10000.00, '2027-01-01', 'pending', 0, NULL, NULL, 'Normal', 1, 'Pending / New Job', 1, 0, NULL, '2026-12-18 08:25:16', '2026-12-18 11:03:07', NULL, NULL, NULL, 'none', NULL, 0),
(3, 'SUW-2026-0003', 1, 'Main Branch', 8, 3, 4, NULL, 'New', 12.00, 58.00, 'New', 'new', '', 'new', 'new', 'New', '', 5, 1, '', '', '[{\"field_key\":\"paper_order_no\",\"label\":\"Paper Order No\",\"value\":\"25\",\"show_in_workshop\":true},{\"field_key\":\"grill_model\",\"label\":\"Grill Model\",\"value\":\"89\",\"show_in_workshop\":true},{\"field_key\":\"order_notes\",\"label\":\"Order Notes\",\"value\":\"tet\",\"show_in_workshop\":true}]', '[35,46]', '[{\"design_id\":35,\"element\":\"Frame Style\"},{\"design_id\":46,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1798521356-3859.png', NULL, 0.00, 0.00, 0.00, '2027-01-12', 'pending', 0, NULL, NULL, 'Normal', 1, 'Pending / New Job', 1, 0, NULL, '2026-12-29 05:16:33', '2026-12-29 05:16:33', NULL, NULL, NULL, 'none', NULL, 0),
(4, 'SUW-2026-0004', 1, 'Main Branch', 8, 3, 6, 'test', 'othernew', 77.00, 78.00, 'othernew', 'othernew', '', 'othernew', 'othernew', 'othernew', '', 4, 1, 'test', 'test', '[]', '[126,15]', '[{\"design_id\":126,\"element\":\"Frame Style\"},{\"design_id\":15,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1798546379-3793.png', NULL, 0.00, 0.00, 0.00, '2027-01-12', 'pending', 0, NULL, NULL, 'Normal', 1, 'Pending / New Job', 1, 0, NULL, '2026-12-29 12:13:43', '2026-12-29 12:13:43', NULL, NULL, NULL, 'none', NULL, 0);

-- --------------------------------------------------------

--
-- Table structure for table `order_jobs`
--

CREATE TABLE `order_jobs` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `job_index` int NOT NULL DEFAULT '1',
  `job_code` varchar(60) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `woodwork_category` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Door',
  `width_inches` decimal(8,2) NOT NULL DEFAULT '36.00',
  `height_inches` decimal(8,2) NOT NULL DEFAULT '84.00',
  `frame_section` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '5 x 3 inch',
  `door_thickness` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '1.75 inch (45mm)',
  `leaf_type` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Single Leaf',
  `wood_species` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Burma Teak',
  `carving_pattern` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `polish_shade` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Natural Teak Matte',
  `hardware` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `quantity` int NOT NULL DEFAULT '1',
  `job_status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'pending',
  `custom_notes` text COLLATE utf8mb4_unicode_ci,
  `workshop_notes` text COLLATE utf8mb4_unicode_ci,
  `custom_fields_json` longtext COLLATE utf8mb4_unicode_ci,
  `reference_design_ids` text COLLATE utf8mb4_unicode_ci,
  `reference_elements` text COLLATE utf8mb4_unicode_ci,
  `ai_output_image_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `order_jobs`
--

INSERT INTO `order_jobs` (`id`, `order_id`, `job_index`, `job_code`, `woodwork_category`, `width_inches`, `height_inches`, `frame_section`, `door_thickness`, `leaf_type`, `wood_species`, `carving_pattern`, `polish_shade`, `hardware`, `quantity`, `job_status`, `custom_notes`, `workshop_notes`, `custom_fields_json`, `reference_design_ids`, `reference_elements`, `ai_output_image_url`, `created_at`, `updated_at`) VALUES
(17, 1, 1, 'SUW-2026-0001-1', 'Window', 72.00, 60.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 1, 'pending', '', '', '[]', '[]', '[]', '', '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(18, 1, 2, 'SUW-2026-0001-2', 'Window', 72.00, 66.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 1, 'pending', '', '', '[]', '[]', '[]', '', '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(19, 1, 3, 'SUW-2026-0001-3', 'Window', 70.00, 48.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 2, 'pending', '', '', '[]', '[]', '[]', '', '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(20, 1, 4, 'SUW-2026-0001-4', 'Window', 48.00, 60.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 1, 'pending', '', '', '[]', '[]', '[]', '', '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(21, 1, 5, 'SUW-2026-0001-5', 'Window', 72.00, 60.00, '4 x 3 inch', '1.25 inch (32mm)', 'Double Leaf', 'Nilambur Teak', '88', 'Natural Teak Matte', '', 2, 'pending', '', '', '[]', '[]', '[]', '', '2026-12-18 04:39:36', '2026-12-18 04:39:36'),
(22, 2, 1, 'SUW-2026-0002-1', 'Door', 70.00, 65.00, '5 x 3 inch', '1.75 inch (45mm)', '', 'Ghana Teak', '55', 'Honey Gold Gloss', '', 2, 'pending', '', '', '[]', '[17,15]', '[{\"design_id\":17,\"element\":\"Frame Style\"},{\"design_id\":15,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1797582189-6428.png', '2026-12-18 08:25:16', '2026-12-18 08:25:16'),
(23, 2, 2, 'SUW-2026-0002-2', 'Wood Frames', 77.00, 65.00, '6 x 3.5 inch', '', '', '', '', '', '', 4, 'pending', '', '', '[]', '[22,23]', '[{\"design_id\":22,\"element\":\"Frame Style\"},{\"design_id\":23,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1797582232-1085.png', '2026-12-18 08:25:16', '2026-12-18 08:25:16'),
(24, 2, 3, 'SUW-2026-0002-3', 'Hard Wood', 74.00, 56.00, '6 x 3.5 inch', '', '', '', '', '', '', 3, 'pending', '', '', '[]', '[24]', '[{\"design_id\":24,\"element\":\"Frame Style\"}]', '/uploads/ai-outputs/ai-combined-1797582267-8049.png', '2026-12-18 08:25:16', '2026-12-18 08:25:16'),
(25, 3, 1, 'SUW-2026-0003', 'New', 12.00, 58.00, 'New', 'new', '', 'new', 'new', 'New', '', 5, 'pending', '', '', '[]', '[35,46]', '[{\"design_id\":35,\"element\":\"Frame Style\"},{\"design_id\":46,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1798521356-3859.png', '2026-12-29 05:16:33', '2026-12-29 05:16:33'),
(26, 4, 1, 'SUW-2026-0004', 'othernew', 77.00, 78.00, 'othernew', 'othernew', '', 'othernew', 'othernew', 'othernew', '', 4, 'pending', 'test', 'test', '[]', '[126,15]', '[{\"design_id\":126,\"element\":\"Frame Style\"},{\"design_id\":15,\"element\":\"Center Carving\"}]', '/uploads/ai-outputs/ai-combined-1798546379-3793.png', '2026-12-29 12:13:43', '2026-12-29 12:13:43');

-- --------------------------------------------------------

--
-- Table structure for table `order_pricing_estimates`
--

CREATE TABLE `order_pricing_estimates` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `wood_species` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Nilambur Teak',
  `plank_tier` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'plank_heavy_rate',
  `compare_enabled` tinyint(1) NOT NULL DEFAULT '0',
  `compare_wood_species` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `size_rows_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `addons_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `summary_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `estimated_total` decimal(12,2) NOT NULL DEFAULT '0.00',
  `final_agreed_price` decimal(12,2) NOT NULL DEFAULT '0.00',
  `advance_amount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `balance_amount` decimal(12,2) NOT NULL DEFAULT '0.00',
  `notes` text COLLATE utf8mb4_unicode_ci,
  `updated_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `order_process_steps`
--

CREATE TABLE `order_process_steps` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `job_item_id` int NOT NULL DEFAULT '0',
  `s_no` tinyint NOT NULL,
  `process_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `planning_date` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `planned_date_iso` date DEFAULT NULL,
  `actual_date` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notify_enabled` tinyint(1) NOT NULL DEFAULT '0',
  `notify_production` tinyint(1) NOT NULL DEFAULT '1',
  `notify_owner` tinyint(1) NOT NULL DEFAULT '1',
  `notify_message` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `revert_reason` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `reverted_at` datetime DEFAULT NULL,
  `reverted_by` int DEFAULT NULL,
  `is_readonly` tinyint(1) NOT NULL DEFAULT '0',
  `updated_by` int DEFAULT NULL,
  `notes` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `order_process_steps`
--

INSERT INTO `order_process_steps` (`id`, `order_id`, `job_item_id`, `s_no`, `process_name`, `planning_date`, `planned_date_iso`, `actual_date`, `notify_enabled`, `notify_production`, `notify_owner`, `notify_message`, `completed_at`, `revert_reason`, `reverted_at`, `reverted_by`, `is_readonly`, `updated_by`, `notes`, `updated_at`) VALUES
(21205, 1, 17, 1, 'SUW-2026-0001-1 (Window)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:36'),
(21206, 1, 17, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:36'),
(21207, 1, 17, 3, 'Customer Name - Mrs.dhivya', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:36'),
(21208, 1, 17, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:36'),
(21209, 1, 17, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:36'),
(21210, 1, 17, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21211, 1, 17, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21212, 1, 17, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21213, 1, 17, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21214, 1, 17, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21215, 1, 17, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21216, 1, 17, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:36'),
(21217, 1, 17, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21218, 1, 17, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21219, 1, 17, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21220, 1, 17, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21221, 1, 17, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21222, 1, 17, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21223, 1, 17, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21224, 1, 17, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21225, 1, 17, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21226, 1, 17, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21227, 1, 17, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21228, 1, 17, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21229, 1, 17, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21230, 1, 17, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21231, 1, 17, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21232, 1, 17, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21233, 1, 17, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21234, 1, 17, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21235, 1, 17, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21236, 1, 17, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21237, 1, 17, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21238, 1, 17, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21239, 1, 17, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21240, 1, 17, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21241, 1, 18, 1, 'SUW-2026-0001-2 (Window)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21242, 1, 18, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21243, 1, 18, 3, 'Customer Name - Mrs.dhivya', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21244, 1, 18, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21245, 1, 18, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21246, 1, 18, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21247, 1, 18, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21248, 1, 18, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21249, 1, 18, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21250, 1, 18, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21251, 1, 18, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21252, 1, 18, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21253, 1, 18, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21254, 1, 18, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21255, 1, 18, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21256, 1, 18, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21257, 1, 18, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21258, 1, 18, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21259, 1, 18, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21260, 1, 18, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21261, 1, 18, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21262, 1, 18, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21263, 1, 18, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21264, 1, 18, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21265, 1, 18, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21266, 1, 18, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21267, 1, 18, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21268, 1, 18, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21269, 1, 18, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21270, 1, 18, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21271, 1, 18, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21272, 1, 18, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21273, 1, 18, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21274, 1, 18, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21275, 1, 18, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21276, 1, 18, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21277, 1, 19, 1, 'SUW-2026-0001-3 (Window)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21278, 1, 19, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21279, 1, 19, 3, 'Customer Name - Mrs.dhivya', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21280, 1, 19, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21281, 1, 19, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21282, 1, 19, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21283, 1, 19, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21284, 1, 19, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21285, 1, 19, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21286, 1, 19, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21287, 1, 19, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21288, 1, 19, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21289, 1, 19, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21290, 1, 19, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21291, 1, 19, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21292, 1, 19, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21293, 1, 19, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21294, 1, 19, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21295, 1, 19, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21296, 1, 19, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21297, 1, 19, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21298, 1, 19, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21299, 1, 19, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21300, 1, 19, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21301, 1, 19, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21302, 1, 19, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21303, 1, 19, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21304, 1, 19, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21305, 1, 19, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21306, 1, 19, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21307, 1, 19, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21308, 1, 19, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21309, 1, 19, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21310, 1, 19, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21311, 1, 19, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21312, 1, 19, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21313, 1, 20, 1, 'SUW-2026-0001-4 (Window)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21314, 1, 20, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21315, 1, 20, 3, 'Customer Name - Mrs.dhivya', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21316, 1, 20, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21317, 1, 20, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21318, 1, 20, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21319, 1, 20, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21320, 1, 20, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21321, 1, 20, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21322, 1, 20, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21323, 1, 20, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21324, 1, 20, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21325, 1, 20, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21326, 1, 20, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21327, 1, 20, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21328, 1, 20, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21329, 1, 20, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21330, 1, 20, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21331, 1, 20, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21332, 1, 20, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21333, 1, 20, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21334, 1, 20, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21335, 1, 20, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21336, 1, 20, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21337, 1, 20, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21338, 1, 20, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21339, 1, 20, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21340, 1, 20, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21341, 1, 20, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21342, 1, 20, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21343, 1, 20, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21344, 1, 20, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21345, 1, 20, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21346, 1, 20, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21347, 1, 20, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21348, 1, 20, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21349, 1, 21, 1, 'SUW-2026-0001-5 (Window)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21350, 1, 21, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21351, 1, 21, 3, 'Customer Name - Mrs.dhivya', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21352, 1, 21, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21353, 1, 21, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 04:39:37'),
(21354, 1, 21, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21355, 1, 21, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21356, 1, 21, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21357, 1, 21, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21358, 1, 21, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21359, 1, 21, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21360, 1, 21, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21361, 1, 21, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21362, 1, 21, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21363, 1, 21, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21364, 1, 21, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21365, 1, 21, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21366, 1, 21, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21367, 1, 21, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21368, 1, 21, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21369, 1, 21, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21370, 1, 21, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21371, 1, 21, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21372, 1, 21, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21373, 1, 21, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21374, 1, 21, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21375, 1, 21, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21376, 1, 21, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21377, 1, 21, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21378, 1, 21, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21379, 1, 21, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21380, 1, 21, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21381, 1, 21, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21382, 1, 21, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21383, 1, 21, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(21384, 1, 21, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 04:39:37'),
(30925, 2, 22, 1, 'SUW-2026-0002-1 (Door)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30926, 2, 22, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30927, 2, 22, 3, 'Customer Name - vanitha', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30928, 2, 22, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30929, 2, 22, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30930, 2, 22, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30931, 2, 22, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30932, 2, 22, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30933, 2, 22, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30934, 2, 22, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30935, 2, 22, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30936, 2, 22, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30937, 2, 22, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30938, 2, 22, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30939, 2, 22, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30940, 2, 22, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30941, 2, 22, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30942, 2, 22, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30943, 2, 22, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30944, 2, 22, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30945, 2, 22, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30946, 2, 22, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30947, 2, 22, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30948, 2, 22, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30949, 2, 22, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30950, 2, 22, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30951, 2, 22, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30952, 2, 22, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30953, 2, 22, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30954, 2, 22, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30955, 2, 22, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30956, 2, 22, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30957, 2, 22, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30958, 2, 22, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30959, 2, 22, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30960, 2, 22, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30961, 2, 23, 1, 'SUW-2026-0002-2 (Wood Frames)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30962, 2, 23, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30963, 2, 23, 3, 'Customer Name - vanitha', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30964, 2, 23, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30965, 2, 23, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30966, 2, 23, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30967, 2, 23, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30968, 2, 23, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30969, 2, 23, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30970, 2, 23, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30971, 2, 23, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30972, 2, 23, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30973, 2, 23, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30974, 2, 23, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30975, 2, 23, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30976, 2, 23, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30977, 2, 23, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30978, 2, 23, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30979, 2, 23, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30980, 2, 23, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30981, 2, 23, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30982, 2, 23, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30983, 2, 23, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30984, 2, 23, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30985, 2, 23, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30986, 2, 23, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30987, 2, 23, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30988, 2, 23, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30989, 2, 23, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30990, 2, 23, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30991, 2, 23, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30992, 2, 23, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30993, 2, 23, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30994, 2, 23, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30995, 2, 23, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30996, 2, 23, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(30997, 2, 24, 1, 'SUW-2026-0002-3 (Hard Wood)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30998, 2, 24, 2, 'Order Date - 18.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(30999, 2, 24, 3, 'Customer Name - vanitha', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(31000, 2, 24, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(31001, 2, 24, 5, 'Delivery Date - 01.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-18 08:25:16'),
(31002, 2, 24, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31003, 2, 24, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31004, 2, 24, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31005, 2, 24, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31006, 2, 24, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31007, 2, 24, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31008, 2, 24, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31009, 2, 24, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31010, 2, 24, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31011, 2, 24, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31012, 2, 24, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31013, 2, 24, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31014, 2, 24, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31015, 2, 24, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31016, 2, 24, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31017, 2, 24, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31018, 2, 24, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31019, 2, 24, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31020, 2, 24, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31021, 2, 24, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31022, 2, 24, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31023, 2, 24, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31024, 2, 24, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31025, 2, 24, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31026, 2, 24, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31027, 2, 24, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31028, 2, 24, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31029, 2, 24, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31030, 2, 24, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31031, 2, 24, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(31032, 2, 24, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-18 08:25:16'),
(34129, 3, 25, 1, 'SUW-2026-0003 (New)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 05:16:34'),
(34130, 3, 25, 2, 'Order Date - 29.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 05:16:34'),
(34131, 3, 25, 3, 'Customer Name - vanitha', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 05:16:34'),
(34132, 3, 25, 4, 'Production Manager Name - Production Team', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 05:16:34'),
(34133, 3, 25, 5, 'Delivery Date - 12.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 05:16:34'),
(34134, 3, 25, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34135, 3, 25, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34136, 3, 25, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34137, 3, 25, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34138, 3, 25, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34139, 3, 25, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34140, 3, 25, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34141, 3, 25, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34142, 3, 25, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34143, 3, 25, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34144, 3, 25, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34145, 3, 25, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34146, 3, 25, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34147, 3, 25, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34148, 3, 25, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34149, 3, 25, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34150, 3, 25, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34151, 3, 25, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34152, 3, 25, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34153, 3, 25, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34154, 3, 25, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34155, 3, 25, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34156, 3, 25, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34157, 3, 25, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34158, 3, 25, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34159, 3, 25, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34160, 3, 25, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34161, 3, 25, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34162, 3, 25, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34163, 3, 25, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(34164, 3, 25, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 05:16:34'),
(35281, 4, 26, 1, 'SUW-2026-0004 (othernew) • test', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 12:13:43'),
(35282, 4, 26, 2, 'Order Date - 29.12.26', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 12:13:43'),
(35283, 4, 26, 3, 'Customer Name - vanitha', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 12:13:43'),
(35284, 4, 26, 4, 'Production Manager Name - thaviproduction', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 12:13:43'),
(35285, 4, 26, 5, 'Delivery Date - 12.01.27', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 1, NULL, NULL, '2026-12-29 12:13:43'),
(35286, 4, 26, 6, 'Design Confirmation Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35287, 4, 26, 7, 'Raw Material Collection Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35288, 4, 26, 8, 'Raw Material Received Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35289, 4, 26, 9, 'Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35290, 4, 26, 10, 'Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35291, 4, 26, 11, 'Seasoning 3rd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35292, 4, 26, 12, 'Natural Seasoning 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35293, 4, 26, 13, 'Natural Seasoning 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35294, 4, 26, 14, 'Plaining Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35295, 4, 26, 15, 'Plaining Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35296, 4, 26, 16, 'Wood on Wheels Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35297, 4, 26, 17, 'Wood on Wheels 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35298, 4, 26, 18, 'Wood on Wheels 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35299, 4, 26, 19, 'Carpenter Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35300, 4, 26, 20, 'Carpenter Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35301, 4, 26, 21, 'CNC Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35302, 4, 26, 22, 'CNC Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35303, 4, 26, 23, 'Hand Carving Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35304, 4, 26, 24, 'Hand Carving Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:43'),
(35305, 4, 26, 25, 'Grill Process 1st Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35306, 4, 26, 26, 'Grill Process 2nd Stage', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35307, 4, 26, 27, 'Finishing Process (Emery)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44');
INSERT INTO `order_process_steps` (`id`, `order_id`, `job_item_id`, `s_no`, `process_name`, `planning_date`, `planned_date_iso`, `actual_date`, `notify_enabled`, `notify_production`, `notify_owner`, `notify_message`, `completed_at`, `revert_reason`, `reverted_at`, `reverted_by`, `is_readonly`, `updated_by`, `notes`, `updated_at`) VALUES
(35308, 4, 26, 28, 'Finishing Process (Primer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35309, 4, 26, 29, 'Finishing Process (Sealer)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35310, 4, 26, 30, 'Finishing Process (Matte)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35311, 4, 26, 31, 'Finishing Process (Glossy)', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35312, 4, 26, 32, 'Finishing Dry Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35313, 4, 26, 33, 'Quality Checking Process', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35314, 4, 26, 34, 'Loading Date', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35315, 4, 26, 35, 'Lorry Transport', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44'),
(35316, 4, 26, 36, 'Delivery Date in Showroom', NULL, NULL, NULL, 0, 1, 1, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, '2026-12-29 12:13:44');

-- --------------------------------------------------------

--
-- Table structure for table `order_progress_photos`
--

CREATE TABLE `order_progress_photos` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `stage_number` tinyint NOT NULL,
  `stage_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `photo_url` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `caption` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `uploaded_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `order_scheduled_notifications`
--

CREATE TABLE `order_scheduled_notifications` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `process_s_no` tinyint DEFAULT NULL,
  `process_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `notify_date` date NOT NULL,
  `title` varchar(180) COLLATE utf8mb4_unicode_ci NOT NULL,
  `message` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `send_to_production` tinyint(1) NOT NULL DEFAULT '1',
  `send_to_owner` tinyint(1) NOT NULL DEFAULT '1',
  `created_by` int DEFAULT NULL,
  `is_sent` tinyint(1) NOT NULL DEFAULT '0',
  `sent_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `order_stage_history`
--

CREATE TABLE `order_stage_history` (
  `id` int NOT NULL,
  `order_id` int NOT NULL,
  `stage_number` tinyint NOT NULL,
  `stage_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `updated_by` int DEFAULT NULL,
  `notes` text COLLATE utf8mb4_unicode_ci,
  `is_blocker` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `order_stage_history`
--

INSERT INTO `order_stage_history` (`id`, `order_id`, `stage_number`, `stage_name`, `updated_by`, `notes`, `is_blocker`, `created_at`) VALUES
(40, 1, 1, 'Pending / New Job', 3, 'Order confirmed and dispatched to Production Workshop (5 jobs, Total Qty: 7)', 0, '2026-12-18 04:39:36'),
(41, 2, 1, 'Pending / New Job', 3, 'Order confirmed and dispatched to Production Workshop (3 jobs, Total Qty: 9)', 0, '2026-12-18 08:25:16'),
(42, 2, 1, 'Bulk Price Updated', 1, 'Bulk price updated: Total ₹15,000 • Advance ₹5,000 • Balance ₹10,000', 0, '2026-12-18 11:03:07'),
(43, 3, 1, 'Pending / New Job', 3, 'Order confirmed and dispatched to Production Workshop', 0, '2026-12-29 05:16:33'),
(44, 4, 1, 'Pending / New Job', 3, 'Order confirmed and dispatched to Production Workshop', 0, '2026-12-29 12:13:43');

-- --------------------------------------------------------

--
-- Table structure for table `pricing_settings`
--

CREATE TABLE `pricing_settings` (
  `id` int NOT NULL,
  `wood_rates_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `charge_items_json` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `cutlist_templates_json` longtext COLLATE utf8mb4_unicode_ci,
  `plank_width_threshold` decimal(6,2) NOT NULL DEFAULT '6.00',
  `planing_rate_per_cft` decimal(10,2) NOT NULL DEFAULT '300.00',
  `seasoning_rate_per_cft` decimal(10,2) NOT NULL DEFAULT '350.00',
  `gst_percent` decimal(5,2) NOT NULL DEFAULT '18.00',
  `gst_wood_only` tinyint(1) NOT NULL DEFAULT '1',
  `round_up_cft` tinyint(1) NOT NULL DEFAULT '0',
  `enable_wood_compare` tinyint(1) NOT NULL DEFAULT '1',
  `ms_grill_rate_per_kg` decimal(10,2) NOT NULL DEFAULT '130.00',
  `extra_charges_note` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `terms_text` text COLLATE utf8mb4_unicode_ci,
  `updated_by` int DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `pricing_settings`
--

INSERT INTO `pricing_settings` (`id`, `wood_rates_json`, `charge_items_json`, `cutlist_templates_json`, `plank_width_threshold`, `planing_rate_per_cft`, `seasoning_rate_per_cft`, `gst_percent`, `gst_wood_only`, `round_up_cft`, `enable_wood_compare`, `ms_grill_rate_per_kg`, `extra_charges_note`, `terms_text`, `updated_by`, `updated_at`) VALUES
(1, '[{\"id\":\"nilambur_teak\",\"name\":\"நிலம்பூர் தேக்கு (Nilambur Teak)\",\"regular_rate\":7000,\"plank_std_rate\":9000,\"plank_heavy_rate\":10000,\"plank_jumbo_rate\":12000},{\"id\":\"mini_burma_teak\",\"name\":\"மினி பர்மா தேக்கு (Mini Burma Teak)\",\"regular_rate\":5000,\"plank_std_rate\":7500,\"plank_heavy_rate\":8500,\"plank_jumbo_rate\":9500},{\"id\":\"burma_teak\",\"name\":\"Burma Teak (A-Grade)\",\"regular_rate\":9500,\"plank_std_rate\":13000,\"plank_heavy_rate\":14000,\"plank_jumbo_rate\":15000},{\"id\":\"ghana_teak\",\"name\":\"Ghana Teak\",\"regular_rate\":5500,\"plank_std_rate\":8000,\"plank_heavy_rate\":9000,\"plank_jumbo_rate\":10500}]', '[{\"id\":\"carving_lakshmi\",\"group\":\"Carving\",\"name\":\"Hand Carving — Centre Lakshmi\",\"unit\":\"Fixed\",\"price\":35000},{\"id\":\"carving_arch\",\"group\":\"Carving\",\"name\":\"Hand Carving — Full Arch \\/ Deity\",\"unit\":\"Fixed\",\"price\":150000},{\"id\":\"carving_karaikudi\",\"group\":\"Carving\",\"name\":\"Hand Carving — Heavy Carved Arch\",\"unit\":\"Fixed\",\"price\":170000},{\"id\":\"carving_mandapa\",\"group\":\"Carving\",\"name\":\"Hand Carving — Mandapa Full Frame\",\"unit\":\"Fixed\",\"price\":375000},{\"id\":\"carving_cnc\",\"group\":\"Carving\",\"name\":\"CNC Design Door\",\"unit\":\"Fixed\",\"price\":6000},{\"id\":\"polish_primer_sealer_lab\",\"group\":\"Polish\",\"name\":\"Primer + Sealer + Polish + Labour\",\"unit\":\"Fixed\",\"price\":50000},{\"id\":\"polish_sealer_primer\",\"group\":\"Polish\",\"name\":\"Sealer + Primer + Polish\",\"unit\":\"Fixed\",\"price\":60000},{\"id\":\"polish_matt\",\"group\":\"Polish\",\"name\":\"Matt Polish \\/ Sealer (Door + நிலை)\",\"unit\":\"Fixed\",\"price\":150000},{\"id\":\"pillar_std\",\"group\":\"Pillars\",\"name\":\"Pillar Design (Standard)\",\"unit\":\"Per Nos\",\"price\":50000},{\"id\":\"pillar_heavy\",\"group\":\"Pillars\",\"name\":\"Pillar Design (7\' Heavy)\",\"unit\":\"Per Nos\",\"price\":65000},{\"id\":\"gajamugam\",\"group\":\"Pillars\",\"name\":\"கஜமுகம் (Gajamugam)\",\"unit\":\"Per Nos\",\"price\":20000},{\"id\":\"yali_35\",\"group\":\"Pillars\",\"name\":\"Yali Design (3½\')\",\"unit\":\"Per Nos\",\"price\":50000},{\"id\":\"labour_door\",\"group\":\"Labour\",\"name\":\"Door \\/ Arch Labour\",\"unit\":\"Fixed\",\"price\":50400},{\"id\":\"labour_heavy\",\"group\":\"Labour\",\"name\":\"Heavy Carved Door Labour\",\"unit\":\"Fixed\",\"price\":67200},{\"id\":\"labour_elevation\",\"group\":\"Labour\",\"name\":\"Full 14\' Elevation Labour\",\"unit\":\"Fixed\",\"price\":280000},{\"id\":\"paste_small\",\"group\":\"Labour\",\"name\":\"Paste + கிளாம்பு (Standard Door)\",\"unit\":\"Fixed\",\"price\":3500},{\"id\":\"paste_mandapa\",\"group\":\"Labour\",\"name\":\"Paste + கிளாம்பு (Mandapa)\",\"unit\":\"Fixed\",\"price\":6500},{\"id\":\"paste_elevation\",\"group\":\"Labour\",\"name\":\"Paste + கிளாம்பு (Full Elevation)\",\"unit\":\"Fixed\",\"price\":7500}]', '[{\"id\":\"tpl_mandapa\",\"name\":\"மண்டப மெயின் வாசல் (Mandapa Main Entrance)\",\"description\":\"Full carved temple mandapa entrance frame + joint arch boards (52.57 CFT)\",\"plank_tier\":\"plank_heavy_rate\",\"regular_rate_override\":6500,\"planing_enabled\":true,\"planing_rate\":350,\"seasoning_enabled\":true,\"seasoning_rate\":350,\"round_up_cft\":false,\"compare_enabled\":false,\"carving_id\":\"carving_mandapa\",\"carving_label\":\"Hand Carving — Mandapa Full Frame\",\"carving_amount\":375000,\"polish_id\":\"polish_matt\",\"polish_label\":\"Sealer + Polish (Door + நிலை)\",\"polish_amount\":150000,\"labour_id\":\"labour_mandapa\",\"labour_label\":\"Mandapa Main Entrance Labour\",\"labour_amount\":60000,\"paste_id\":\"paste_mandapa\",\"paste_label\":\"Paste + கிளாம்பு (Mandapa)\",\"paste_amount\":6500,\"cnc_amount\":0,\"grill_kg\":0,\"extra_items\":[],\"size_rows\":[{\"id\":\"m1\",\"label\":\"Heavy Mandapa Beam (12×5)\",\"width_in\":12,\"thick_in\":5,\"length_ft\":40,\"qty\":1,\"is_joint\":false},{\"id\":\"m2\",\"label\":\"Joint Arch Board (45×2.5)\",\"width_in\":45,\"thick_in\":2.5,\"length_ft\":8,\"qty\":2,\"is_joint\":true},{\"id\":\"m3\",\"label\":\"Joint Shutter (36×2.5)\",\"width_in\":36,\"thick_in\":2.5,\"length_ft\":12,\"qty\":1,\"is_joint\":true},{\"id\":\"m4\",\"label\":\"Side Board (8×2.5)\",\"width_in\":8,\"thick_in\":2.5,\"length_ft\":42,\"qty\":1,\"is_joint\":false},{\"id\":\"m5\",\"label\":\"Border Plank (10×2.5)\",\"width_in\":10,\"thick_in\":2.5,\"length_ft\":5,\"qty\":2,\"is_joint\":false},{\"id\":\"m6\",\"label\":\"Regular Frame (5×2.5)\",\"width_in\":5,\"thick_in\":2.5,\"length_ft\":96,\"qty\":1,\"is_joint\":false}]},{\"id\":\"tpl_karaikudi\",\"name\":\"Karaikudi Carved Main Arch Door\",\"description\":\"Traditional heavy carved nilai & crown arch frame (32.15 CFT)\",\"plank_tier\":\"plank_heavy_rate\",\"regular_rate_override\":7000,\"planing_enabled\":true,\"planing_rate\":200,\"seasoning_enabled\":true,\"seasoning_rate\":350,\"round_up_cft\":false,\"compare_enabled\":false,\"carving_id\":\"carving_karaikudi\",\"carving_label\":\"Hand Carving — Heavy Carved Arch\",\"carving_amount\":170000,\"polish_id\":\"polish_primer_sealer_lab\",\"polish_label\":\"Primer + Sealer + Polish + Labour\",\"polish_amount\":50000,\"labour_id\":\"labour_door\",\"labour_label\":\"Door \\/ Arch Labour\",\"labour_amount\":50400,\"paste_id\":\"paste_small\",\"paste_label\":\"Paste + கிளாம்பு (Standard Door)\",\"paste_amount\":3500,\"cnc_amount\":0,\"grill_kg\":0,\"extra_items\":[],\"size_rows\":[{\"id\":\"k1\",\"label\":\"Heavy Nilai (9×6)\",\"width_in\":9,\"thick_in\":6,\"length_ft\":22,\"qty\":1,\"is_joint\":false},{\"id\":\"k2\",\"label\":\"Arch Crown (18×4)\",\"width_in\":18,\"thick_in\":4,\"length_ft\":8,\"qty\":1,\"is_joint\":false},{\"id\":\"k3\",\"label\":\"Joint Shutter (22×2.5)\",\"width_in\":22,\"thick_in\":2.5,\"length_ft\":7,\"qty\":2,\"is_joint\":true},{\"id\":\"k4\",\"label\":\"Top Arch Plank (24×2.5)\",\"width_in\":24,\"thick_in\":2.5,\"length_ft\":8.5,\"qty\":1,\"is_joint\":false},{\"id\":\"k5\",\"label\":\"Side Carved Plank (12×2.5)\",\"width_in\":12,\"thick_in\":2.5,\"length_ft\":8.5,\"qty\":2,\"is_joint\":false},{\"id\":\"k6\",\"label\":\"Regular Frame A (5×2.5)\",\"width_in\":5,\"thick_in\":2.5,\"length_ft\":45,\"qty\":1,\"is_joint\":false},{\"id\":\"k7\",\"label\":\"Regular Frame B (5×2.5)\",\"width_in\":5,\"thick_in\":2.5,\"length_ft\":7,\"qty\":4,\"is_joint\":false},{\"id\":\"k8\",\"label\":\"Regular Frame C (6×2.5)\",\"width_in\":6,\"thick_in\":2.5,\"length_ft\":2.5,\"qty\":4,\"is_joint\":false}]},{\"id\":\"tpl_deity_pillars\",\"name\":\"Triple-Deity + Lion Pillars Door (2-Wood Compare)\",\"description\":\"Ganesha-Lakshmi-Murugan top panel + 2 Pillars + 2 கஜமுகம் (37.70 CFT)\",\"plank_tier\":\"plank_std_rate\",\"regular_rate_override\":6500,\"planing_enabled\":true,\"planing_rate\":200,\"seasoning_enabled\":false,\"seasoning_rate\":0,\"round_up_cft\":false,\"compare_enabled\":true,\"carving_id\":\"carving_arch\",\"carving_label\":\"Hand Carving — Full Arch \\/ Deity\",\"carving_amount\":150000,\"polish_id\":\"polish_sealer_primer\",\"polish_label\":\"Sealer + Primer + Polish\",\"polish_amount\":60000,\"labour_id\":\"labour_heavy\",\"labour_label\":\"Heavy Carved Door Labour\",\"labour_amount\":67200,\"paste_id\":\"paste_small\",\"paste_label\":\"Paste + கிளாம்பு (Standard Door)\",\"paste_amount\":3500,\"cnc_amount\":0,\"grill_kg\":0,\"extra_items\":[{\"id\":\"ex_p\",\"name\":\"Pillar Design (Standard)\",\"qty\":2,\"rate\":50000},{\"id\":\"ex_g\",\"name\":\"கஜமுகம் (Gajamugam)\",\"qty\":2,\"rate\":20000}],\"size_rows\":[{\"id\":\"c1\",\"label\":\"Main Frame (9×5)\",\"width_in\":9,\"thick_in\":5,\"length_ft\":23,\"qty\":1,\"is_joint\":false},{\"id\":\"c2\",\"label\":\"Top Carving Panel (24×4)\",\"width_in\":24,\"thick_in\":4,\"length_ft\":9,\"qty\":1,\"is_joint\":false},{\"id\":\"c3\",\"label\":\"Top Backing (24×2)\",\"width_in\":24,\"thick_in\":2,\"length_ft\":9,\"qty\":1,\"is_joint\":false},{\"id\":\"c4\",\"label\":\"Side Planks (12×2)\",\"width_in\":12,\"thick_in\":2,\"length_ft\":31,\"qty\":1,\"is_joint\":false},{\"id\":\"c5\",\"label\":\"Door Shutter (30×2.5)\",\"width_in\":30,\"thick_in\":2.5,\"length_ft\":14,\"qty\":1,\"is_joint\":false},{\"id\":\"c6\",\"label\":\"Side Board (8×2.5)\",\"width_in\":8,\"thick_in\":2.5,\"length_ft\":2.5,\"qty\":2,\"is_joint\":false},{\"id\":\"c7\",\"label\":\"Frame A (6×2.5)\",\"width_in\":6,\"thick_in\":2.5,\"length_ft\":33,\"qty\":1,\"is_joint\":false},{\"id\":\"c8\",\"label\":\"Frame B (5×2)\",\"width_in\":5,\"thick_in\":2,\"length_ft\":13,\"qty\":1,\"is_joint\":false},{\"id\":\"c9\",\"label\":\"Frame C (6×3)\",\"width_in\":6,\"thick_in\":3,\"length_ft\":13,\"qty\":1,\"is_joint\":false},{\"id\":\"c10\",\"label\":\"Frame D (5×2.5)\",\"width_in\":5,\"thick_in\":2.5,\"length_ft\":8,\"qty\":2,\"is_joint\":false},{\"id\":\"c11\",\"label\":\"Frame E (5×2)\",\"width_in\":5,\"thick_in\":2,\"length_ft\":7,\"qty\":2,\"is_joint\":false}]},{\"id\":\"tpl_elevation_14ft\",\"name\":\"14\' Full Gajalakshmi Elevation (With Side Windows)\",\"description\":\"Full 14ft elevation cladding, double door, 2 side windows, 7ft pillars, Yali & MS grill (96.62 CFT)\",\"plank_tier\":\"plank_jumbo_rate\",\"regular_rate_override\":7000,\"planing_enabled\":true,\"planing_rate\":300,\"seasoning_enabled\":true,\"seasoning_rate\":300,\"round_up_cft\":true,\"compare_enabled\":false,\"carving_id\":\"carving_lakshmi\",\"carving_label\":\"Hand Carving — Centre Lakshmi\",\"carving_amount\":35000,\"polish_id\":\"polish_matt\",\"polish_label\":\"Matt Polish\",\"polish_amount\":150000,\"labour_id\":\"labour_elevation\",\"labour_label\":\"Full 14\' Elevation Labour\",\"labour_amount\":280000,\"paste_id\":\"paste_elevation\",\"paste_label\":\"Paste + கிளாம்பு (Full Elevation)\",\"paste_amount\":7500,\"cnc_amount\":6000,\"grill_kg\":110,\"extra_items\":[{\"id\":\"ex_y\",\"name\":\"Yali Design (3½\')\",\"qty\":2,\"rate\":50000},{\"id\":\"ex_p7\",\"name\":\"Pillar Design (7\' Heavy)\",\"qty\":2,\"rate\":65000}],\"size_rows\":[{\"id\":\"l1\",\"label\":\"Main Heavy Beam (12×5)\",\"width_in\":12,\"thick_in\":5,\"length_ft\":78.5,\"qty\":1,\"is_joint\":false},{\"id\":\"l2\",\"label\":\"Side Strip (13×2)\",\"width_in\":13,\"thick_in\":2,\"length_ft\":10,\"qty\":2,\"is_joint\":false},{\"id\":\"l3\",\"label\":\"Top Header (30×2)\",\"width_in\":30,\"thick_in\":2,\"length_ft\":16,\"qty\":1,\"is_joint\":false},{\"id\":\"l4\",\"label\":\"Window Frame A (4×2.5)\",\"width_in\":4,\"thick_in\":2.5,\"length_ft\":42,\"qty\":1,\"is_joint\":false},{\"id\":\"l5\",\"label\":\"Window Frame B (4×2.5)\",\"width_in\":4,\"thick_in\":2.5,\"length_ft\":68,\"qty\":1,\"is_joint\":false},{\"id\":\"l6\",\"label\":\"Cornice Plank (12×1.5)\",\"width_in\":12,\"thick_in\":1.5,\"length_ft\":14,\"qty\":1,\"is_joint\":false},{\"id\":\"l7\",\"label\":\"Joint Board 1 (33×2)\",\"width_in\":33,\"thick_in\":2,\"length_ft\":2.5,\"qty\":1,\"is_joint\":true},{\"id\":\"l8\",\"label\":\"Joint Board 2 (63×2)\",\"width_in\":63,\"thick_in\":2,\"length_ft\":4.5,\"qty\":1,\"is_joint\":true},{\"id\":\"l9\",\"label\":\"Heavy Shutter (38×4)\",\"width_in\":38,\"thick_in\":4,\"length_ft\":16,\"qty\":1,\"is_joint\":false},{\"id\":\"l10\",\"label\":\"Side Frame (6×2.5)\",\"width_in\":6,\"thick_in\":2.5,\"length_ft\":9,\"qty\":4,\"is_joint\":false},{\"id\":\"l11\",\"label\":\"Wide Plank (36×2)\",\"width_in\":36,\"thick_in\":2,\"length_ft\":16,\"qty\":1,\"is_joint\":false},{\"id\":\"l12\",\"label\":\"Support Plank (8×2.5)\",\"width_in\":8,\"thick_in\":2.5,\"length_ft\":3,\"qty\":4,\"is_joint\":false},{\"id\":\"l13\",\"label\":\"Cladding Plank (10×2.5)\",\"width_in\":10,\"thick_in\":2.5,\"length_ft\":8.5,\"qty\":6,\"is_joint\":false}]},{\"id\":\"tpl_std_door\",\"name\":\"Standard Main Door (Frame + Shutter)\",\"description\":\"Basic 2-row main entrance door template (Nilai Frame + Door Shutter)\",\"plank_tier\":\"plank_heavy_rate\",\"regular_rate_override\":null,\"planing_enabled\":true,\"planing_rate\":300,\"seasoning_enabled\":true,\"seasoning_rate\":350,\"round_up_cft\":false,\"compare_enabled\":false,\"carving_id\":\"carving_lakshmi\",\"carving_label\":\"Hand Carving — Centre Lakshmi\",\"carving_amount\":35000,\"polish_id\":\"polish_sealer_primer\",\"polish_label\":\"Sealer + Primer + Polish\",\"polish_amount\":60000,\"labour_id\":\"labour_door\",\"labour_label\":\"Door \\/ Arch Labour\",\"labour_amount\":50400,\"paste_id\":\"paste_small\",\"paste_label\":\"Paste + கிளாம்பு (Standard Door)\",\"paste_amount\":3500,\"cnc_amount\":0,\"grill_kg\":0,\"extra_items\":[],\"size_rows\":[{\"id\":\"s1\",\"label\":\"Main Frame (5×3)\",\"width_in\":5,\"thick_in\":3,\"length_ft\":17.5,\"qty\":1,\"is_joint\":false},{\"id\":\"s2\",\"label\":\"Door Shutter (42×1.75)\",\"width_in\":42,\"thick_in\":1.75,\"length_ft\":7,\"qty\":1,\"is_joint\":false}]}]', 6.00, 300.00, 350.00, 18.00, 1, 0, 1, 130.00, 'Extra: Delivery, Door Hardwares, Locks, Handles, Glass & Site Fitting charges separate.', '1. டெலிவரி கட்டணம் தனி (Delivery charges extra).\n2. டோர் ஹார்ட்வேர்ஸ், லாக் கைப்பிடி, க்ளாஸ் etc தனி.\n3. டோர் பிட்டிங் & சைட் ஒர்க் கட்டணம் தனி.\n4. ஸ்பெஷல் கிரில் மாடல் ஆக இருந்தால் தனி ரேட் வரும்.\n5. உங்களுக்கான பிரத்யேகமான அளவில் பொருட்களை டிசைன் செய்ய வேண்டி இருப்பதால் ரிட்டர்ன் கிடையாது.\n6. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த தேதியில் இருந்து ஒரு வாரத்தில் டெலிவரி செய்யப்படும்.\n7. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த பிறகு திரும்ப டிசைன் & மாடல் மாற்ற ஏற்றுக்கொள்ளப்பட மாட்டாது.\n8. பிட்டிங் கார்பென்டர் தேவைப்பட்டால் 6 நாட்களுக்கு முன் அவர்களை புக் செய்யவேண்டும்.\n9. அளவு எடுக்கும் இடத்தில் ஆர்டர் கொடுப்பவர் உடன் இருக்க வேண்டும்.', NULL, '2026-12-01 10:06:48');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int NOT NULL,
  `name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(160) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `password_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role` enum('admin','owner','sales','production') COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `name`, `email`, `phone`, `password_hash`, `role`, `is_active`, `created_at`, `updated_at`) VALUES
(1, 'Admin', 'admin@wooden.com', '7603970435', '$2y$10$9y7WbDlaTeB2K58cnUVvzOASaOqp5XN/XxnLMsbSKwDWUuHaMZnSa', 'admin', 1, '2026-11-23 05:40:54', '2026-11-23 11:47:37'),
(2, 'Owner', 'owner@wooden.com', '7603970435', '$2y$10$9y7WbDlaTeB2K58cnUVvzOASaOqp5XN/XxnLMsbSKwDWUuHaMZnSa', 'owner', 1, '2026-11-23 05:40:54', '2026-11-23 11:47:37'),
(3, 'Sales Team', 'sales@wooden.com', '7603970435', '$2y$10$9y7WbDlaTeB2K58cnUVvzOASaOqp5XN/XxnLMsbSKwDWUuHaMZnSa', 'sales', 1, '2026-11-23 05:40:54', '2026-11-23 11:47:37'),
(4, 'Production Team', 'production@wooden.com', '7603970435', '$2y$10$9y7WbDlaTeB2K58cnUVvzOASaOqp5XN/XxnLMsbSKwDWUuHaMZnSa', 'production', 1, '2026-11-23 05:40:54', '2026-11-23 11:47:37'),
(5, 'thanvisales', 'thanvisales@wooden.com', '667777', '$2y$10$Po5Ru.WzcQLQ0lUyF8Ze4ezUz3YocBXIB6Kxj3v35DDutmdkSOAey', 'sales', 1, '2026-12-09 09:16:07', '2026-12-09 09:16:07'),
(6, 'thaviproduction', 'thanviproduction@wooden.com', '7788', '$2y$10$HrcyCJ0.AKp14DJgGT.bauno1sclnYQeUbhb35o900Tm9SJoQfvC.', 'production', 1, '2026-12-09 09:17:06', '2026-12-09 09:17:06'),
(7, 'thavitech', 'thanvitech@wooden.com', '2233', '$2y$10$Ph7UkGATK9V8dp.Q9fbmmedcob35hXNGDc2PIF8c9YMK58ZvblDKO', 'owner', 1, '2026-12-09 09:17:48', '2026-12-09 09:17:48');

-- --------------------------------------------------------

--
-- Table structure for table `wooden_categories`
--

CREATE TABLE `wooden_categories` (
  `id` int NOT NULL,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `sort_order` int NOT NULL DEFAULT '0',
  `created_by` int DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `wooden_categories`
--

INSERT INTO `wooden_categories` (`id`, `name`, `description`, `is_active`, `sort_order`, `created_by`, `created_at`, `updated_at`) VALUES
(1, 'Door', 'Main entrance doors, pooja doors, carved teak & single/double leaf doors', 1, 1, NULL, '2026-11-25 11:37:28', '2026-11-25 11:37:28'),
(2, 'Wood Frames', 'Carved teak nilai frames, chowkhats, pillars & window frames', 1, 2, NULL, '2026-11-25 11:37:28', '2026-11-25 11:37:28'),
(3, 'Hard Wood', 'Seasoned A-grade Burma teak, sal wood & timber sections', 1, 3, NULL, '2026-11-25 11:37:28', '2026-11-25 11:37:28');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `branches`
--
ALTER TABLE `branches`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `name` (`name`),
  ADD KEY `idx_branches_active` (`is_active`),
  ADD KEY `idx_branches_sort` (`sort_order`);

--
-- Indexes for table `customers`
--
ALTER TABLE `customers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `mobile` (`mobile`),
  ADD KEY `idx_customers_mobile` (`mobile`),
  ADD KEY `fk_customers_created_by` (`created_by`);

--
-- Indexes for table `customer_otps`
--
ALTER TABLE `customer_otps`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_otp_mobile` (`mobile`);

--
-- Indexes for table `design_catalog`
--
ALTER TABLE `design_catalog`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_catalog_category` (`category`),
  ADD KEY `idx_catalog_wood` (`wood_species`),
  ADD KEY `idx_catalog_archived` (`is_archived`),
  ADD KEY `fk_catalog_created_by` (`created_by`);

--
-- Indexes for table `fcm_device_tokens`
--
ALTER TABLE `fcm_device_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `fcm_token` (`fcm_token`),
  ADD KEY `idx_fcm_staff` (`recipient_type`,`user_id`,`is_active`),
  ADD KEY `idx_fcm_customer` (`recipient_type`,`customer_id`,`is_active`);

--
-- Indexes for table `master_settings`
--
ALTER TABLE `master_settings`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_user_order_type_date` (`user_id`,`order_id`,`type`,`notify_for_date`),
  ADD KEY `idx_notif_user_read` (`user_id`,`is_read`),
  ADD KEY `idx_notif_order` (`order_id`);

--
-- Indexes for table `orders`
--
ALTER TABLE `orders`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `job_id` (`job_id`),
  ADD KEY `idx_orders_job_id` (`job_id`),
  ADD KEY `idx_orders_stage` (`current_stage`),
  ADD KEY `idx_orders_delivery` (`expected_delivery_date`),
  ADD KEY `idx_orders_dispatched` (`is_dispatched`),
  ADD KEY `fk_orders_customer` (`customer_id`),
  ADD KEY `fk_orders_sales` (`sales_user_id`),
  ADD KEY `fk_orders_production` (`assigned_production_user_id`),
  ADD KEY `idx_orders_branch` (`branch_id`);

--
-- Indexes for table `order_jobs`
--
ALTER TABLE `order_jobs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_order_jobs_order` (`order_id`);

--
-- Indexes for table `order_pricing_estimates`
--
ALTER TABLE `order_pricing_estimates`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `order_id` (`order_id`),
  ADD KEY `idx_order_pricing_order` (`order_id`);

--
-- Indexes for table `order_process_steps`
--
ALTER TABLE `order_process_steps`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_order_job_sno` (`order_id`,`job_item_id`,`s_no`),
  ADD KEY `idx_process_order` (`order_id`),
  ADD KEY `fk_process_user` (`updated_by`),
  ADD KEY `idx_process_planned_iso` (`planned_date_iso`),
  ADD KEY `idx_process_job_item` (`job_item_id`);

--
-- Indexes for table `order_progress_photos`
--
ALTER TABLE `order_progress_photos`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_photos_order` (`order_id`),
  ADD KEY `fk_photos_user` (`uploaded_by`);

--
-- Indexes for table `order_scheduled_notifications`
--
ALTER TABLE `order_scheduled_notifications`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_sched_notif_order` (`order_id`),
  ADD KEY `idx_sched_notif_date` (`notify_date`,`is_sent`),
  ADD KEY `fk_sched_notif_creator` (`created_by`);

--
-- Indexes for table `order_stage_history`
--
ALTER TABLE `order_stage_history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_history_order` (`order_id`),
  ADD KEY `fk_history_user` (`updated_by`);

--
-- Indexes for table `pricing_settings`
--
ALTER TABLE `pricing_settings`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD KEY `idx_users_role` (`role`),
  ADD KEY `idx_users_active` (`is_active`);

--
-- Indexes for table `wooden_categories`
--
ALTER TABLE `wooden_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `name` (`name`),
  ADD KEY `idx_wooden_categories_active` (`is_active`),
  ADD KEY `idx_wooden_categories_sort` (`sort_order`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `branches`
--
ALTER TABLE `branches`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `customers`
--
ALTER TABLE `customers`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT for table `customer_otps`
--
ALTER TABLE `customer_otps`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=34;

--
-- AUTO_INCREMENT for table `design_catalog`
--
ALTER TABLE `design_catalog`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=142;

--
-- AUTO_INCREMENT for table `fcm_device_tokens`
--
ALTER TABLE `fcm_device_tokens`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=47;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=97551;

--
-- AUTO_INCREMENT for table `orders`
--
ALTER TABLE `orders`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT for table `order_jobs`
--
ALTER TABLE `order_jobs`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=27;

--
-- AUTO_INCREMENT for table `order_pricing_estimates`
--
ALTER TABLE `order_pricing_estimates`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `order_process_steps`
--
ALTER TABLE `order_process_steps`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=35785;

--
-- AUTO_INCREMENT for table `order_progress_photos`
--
ALTER TABLE `order_progress_photos`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `order_scheduled_notifications`
--
ALTER TABLE `order_scheduled_notifications`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `order_stage_history`
--
ALTER TABLE `order_stage_history`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=45;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `wooden_categories`
--
ALTER TABLE `wooden_categories`
  MODIFY `id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `customers`
--
ALTER TABLE `customers`
  ADD CONSTRAINT `fk_customers_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `design_catalog`
--
ALTER TABLE `design_catalog`
  ADD CONSTRAINT `fk_catalog_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `notifications`
--
ALTER TABLE `notifications`
  ADD CONSTRAINT `fk_notif_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_notif_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `orders`
--
ALTER TABLE `orders`
  ADD CONSTRAINT `fk_orders_customer` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE RESTRICT,
  ADD CONSTRAINT `fk_orders_production` FOREIGN KEY (`assigned_production_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_orders_sales` FOREIGN KEY (`sales_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `order_jobs`
--
ALTER TABLE `order_jobs`
  ADD CONSTRAINT `fk_order_jobs_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `order_pricing_estimates`
--
ALTER TABLE `order_pricing_estimates`
  ADD CONSTRAINT `fk_order_pricing_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `order_process_steps`
--
ALTER TABLE `order_process_steps`
  ADD CONSTRAINT `fk_process_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_process_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `order_progress_photos`
--
ALTER TABLE `order_progress_photos`
  ADD CONSTRAINT `fk_photos_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_photos_user` FOREIGN KEY (`uploaded_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `order_scheduled_notifications`
--
ALTER TABLE `order_scheduled_notifications`
  ADD CONSTRAINT `fk_sched_notif_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_sched_notif_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `order_stage_history`
--
ALTER TABLE `order_stage_history`
  ADD CONSTRAINT `fk_history_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_history_user` FOREIGN KEY (`updated_by`) REFERENCES `users` (`id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

-- WoodCraft Incremental SQL Migration Script (MySQL / phpMyAdmin)
-- Note: php_api/helpers/db.php also runs these schema updates automatically on API requests.
-- Run this script directly in phpMyAdmin if upgrading an existing live database manually.

-- 1. Branches & Master Settings tables
CREATE TABLE IF NOT EXISTS branches (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL UNIQUE,
  branch_code VARCHAR(40) NOT NULL DEFAULT '',
  order_prefix VARCHAR(30) NOT NULL,
  city VARCHAR(100) NOT NULL DEFAULT '',
  address VARCHAR(255) NOT NULL DEFAULT '',
  phone VARCHAR(30) NOT NULL DEFAULT '',
  manager_name VARCHAR(120) NOT NULL DEFAULT '',
  email VARCHAR(120) NOT NULL DEFAULT '',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0,
  created_by INT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_branches_active (is_active),
  INDEX idx_branches_sort (sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- If branches already existed before master detail columns:
ALTER TABLE branches
  ADD COLUMN branch_code VARCHAR(40) NOT NULL DEFAULT '' AFTER name,
  ADD COLUMN city VARCHAR(100) NOT NULL DEFAULT '' AFTER order_prefix,
  ADD COLUMN manager_name VARCHAR(120) NOT NULL DEFAULT '' AFTER phone,
  ADD COLUMN email VARCHAR(120) NOT NULL DEFAULT '' AFTER manager_name;

INSERT IGNORE INTO branches (name, branch_code, order_prefix, city, address, phone, manager_name, email, is_active, sort_order)
VALUES ('Main Branch', 'MAIN', 'SUW', '', '', '', '', '', 1, 1);

CREATE TABLE IF NOT EXISTS master_settings (
  id INT PRIMARY KEY,
  order_form_fields_json LONGTEXT NOT NULL,
  select_masters_json LONGTEXT NOT NULL,
  gemini_api_key VARCHAR(255) NULL,
  price_unlock_code VARCHAR(80) NOT NULL DEFAULT '1234',
  updated_by INT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- If master_settings already existed without price_unlock_code:
ALTER TABLE master_settings
  ADD COLUMN price_unlock_code VARCHAR(80) NOT NULL DEFAULT '1234' AFTER gemini_api_key;

-- 2. Multi-Job child table
CREATE TABLE IF NOT EXISTS order_jobs (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  job_index INT NOT NULL DEFAULT 1,
  job_code VARCHAR(60) NULL,
  woodwork_category VARCHAR(100) NOT NULL DEFAULT 'Door',
  width_inches DECIMAL(8, 2) NOT NULL DEFAULT 36.00,
  height_inches DECIMAL(8, 2) NOT NULL DEFAULT 84.00,
  frame_section VARCHAR(120) NOT NULL DEFAULT '5 x 3 inch',
  door_thickness VARCHAR(100) NOT NULL DEFAULT '1.75 inch (45mm)',
  leaf_type VARCHAR(100) NOT NULL DEFAULT 'Single Leaf',
  wood_species VARCHAR(120) NOT NULL DEFAULT 'Burma Teak',
  carving_pattern VARCHAR(255) NULL,
  polish_shade VARCHAR(120) NOT NULL DEFAULT 'Natural Teak Matte',
  hardware VARCHAR(255) NULL,
  quantity INT NOT NULL DEFAULT 1,
  custom_notes TEXT NULL,
  workshop_notes TEXT NULL,
  custom_fields_json LONGTEXT NULL,
  reference_design_ids TEXT NULL,
  reference_elements TEXT NULL,
  ai_output_image_url VARCHAR(500) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_order_jobs_order (order_id),
  CONSTRAINT fk_order_jobs_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE order_jobs
  ADD COLUMN job_status VARCHAR(20) NOT NULL DEFAULT 'pending' AFTER quantity;

-- 3. Orders table additions (Branch, Multi-Job, Custom Fields, Job Sheet, Half/Full Delivery)
ALTER TABLE orders
  ADD COLUMN branch_id INT NULL AFTER job_id,
  ADD COLUMN branch_name VARCHAR(120) NULL AFTER branch_id,
  ADD COLUMN job_count INT NOT NULL DEFAULT 1 AFTER quantity,
  ADD COLUMN custom_fields_json LONGTEXT NULL AFTER workshop_notes,
  ADD COLUMN job_sheet_url VARCHAR(500) NULL AFTER ai_output_image_url,
  ADD COLUMN delivery_status VARCHAR(30) NOT NULL DEFAULT 'pending' AFTER expected_delivery_date,
  ADD COLUMN delivered_qty INT NOT NULL DEFAULT 0 AFTER delivery_status,
  ADD COLUMN delivery_notes VARCHAR(255) NULL AFTER delivered_qty,
  ADD COLUMN delivery_updated_at DATETIME NULL AFTER delivery_notes,
  ADD INDEX idx_orders_branch (branch_id);

-- Expand VARCHAR/ENUM columns to support custom Select Box master values
ALTER TABLE orders
  MODIFY COLUMN leaf_type VARCHAR(100) NOT NULL DEFAULT 'Single Leaf',
  MODIFY COLUMN priority VARCHAR(60) NOT NULL DEFAULT 'Normal',
  MODIFY COLUMN frame_section VARCHAR(120) NOT NULL DEFAULT '5 x 3 inch',
  MODIFY COLUMN door_thickness VARCHAR(100) NOT NULL DEFAULT '1.75 inch (45mm)',
  MODIFY COLUMN carving_pattern VARCHAR(255) NULL,
  MODIFY COLUMN hardware VARCHAR(255) NULL;

-- Ensure 'Window' category exists
INSERT IGNORE INTO wooden_categories (name, description, is_active, sort_order)
VALUES ('Window', 'Wooden window frames, shutters & ventilators', 1, 2);

-- 4. Order Process Steps additions (Per-Job Tracking & Revert-to-Pending Reason)
ALTER TABLE order_process_steps
  ADD COLUMN job_item_id INT NOT NULL DEFAULT 0 AFTER order_id,
  ADD COLUMN revert_reason VARCHAR(500) NULL AFTER completed_at,
  ADD COLUMN reverted_at DATETIME NULL AFTER revert_reason,
  ADD COLUMN reverted_by INT NULL AFTER reverted_at,
  ADD INDEX idx_process_job_item (job_item_id);

-- Update unique index from (order_id, s_no) to (order_id, job_item_id, s_no)
ALTER TABLE order_process_steps DROP INDEX uniq_order_sno;
ALTER TABLE order_process_steps ADD UNIQUE KEY uniq_order_job_sno (order_id, job_item_id, s_no);

-- 5. Firebase Cloud Messaging (FCM v1) Device Tokens & Notification Status Tracking
CREATE TABLE IF NOT EXISTS fcm_device_tokens (
  id INT AUTO_INCREMENT PRIMARY KEY,
  recipient_type ENUM('staff', 'customer') NOT NULL DEFAULT 'staff',
  user_id INT NULL,
  customer_id INT NULL,
  role VARCHAR(30) NULL,
  app_id VARCHAR(60) NOT NULL DEFAULT 'staff_app',
  platform VARCHAR(30) NOT NULL DEFAULT 'android',
  device_name VARCHAR(120) NULL,
  fcm_token VARCHAR(512) NOT NULL UNIQUE,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  last_seen_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_fcm_staff (recipient_type, user_id, is_active),
  INDEX idx_fcm_customer (recipient_type, customer_id, is_active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE notifications
  ADD COLUMN fcm_sent_at DATETIME NULL AFTER is_read,
  ADD COLUMN fcm_status VARCHAR(40) NULL AFTER fcm_sent_at;

ALTER TABLE master_settings
  ADD COLUMN firebase_service_account_json LONGTEXT NULL AFTER price_unlock_code,
  ADD COLUMN firebase_project_id VARCHAR(120) NULL AFTER firebase_service_account_json,
  ADD COLUMN fcm_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER firebase_project_id;

-- 6. Readymade Division Report Fields (Editable from Order View)
ALTER TABLE orders
  ADD COLUMN incharge_name VARCHAR(120) NULL AFTER production_place,
  ADD COLUMN report_order_no VARCHAR(80) NULL AFTER incharge_name,
  ADD COLUMN report_order_date DATE NULL AFTER report_order_no,
  ADD COLUMN delivery_hold_status VARCHAR(20) NOT NULL DEFAULT 'none' AFTER delivery_updated_at,
  ADD COLUMN process_details_note VARCHAR(500) NULL AFTER delivery_hold_status,
  ADD COLUMN process_details_highlight TINYINT(1) NOT NULL DEFAULT 0 AFTER process_details_note;

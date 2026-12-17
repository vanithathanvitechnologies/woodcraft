<?php
date_default_timezone_set('Asia/Kolkata');
require_once __DIR__ . '/../config.php';

function getDb(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOST . ';port=' . DB_PORT . ';dbname=' . DB_NAME . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
        try {
            $pdo->exec("SET time_zone = '+05:30'");
        } catch (Throwable $e) {
            // Ignore if restricted
        }
        ensureAppSchemaPhp($pdo);
    }
    return $pdo;
}

function ensureColumnExistsPhp(PDO $pdo, string $table, string $column, string $definition): void {
    try {
        $col = $pdo->query("SHOW COLUMNS FROM `$table` LIKE " . $pdo->quote($column))->fetch();
        if (!$col) {
            $pdo->exec("ALTER TABLE `$table` ADD COLUMN `$column` $definition");
        }
    } catch (Throwable $e) {
        // Ignore if table doesn't exist yet or column already added concurrently
    }
}

function ensureAppSchemaPhp(PDO $pdo): void {
    static $checked = false;
    if ($checked) return;
    $checked = true;

    ensureColumnExistsPhp($pdo, 'orders', 'production_place', 'VARCHAR(180) NULL AFTER assigned_production_user_id');
    ensureColumnExistsPhp($pdo, 'orders', 'branch_id', 'INT NULL AFTER job_id');
    ensureColumnExistsPhp($pdo, 'orders', 'branch_name', 'VARCHAR(120) NULL AFTER branch_id');
    ensureColumnExistsPhp($pdo, 'orders', 'job_count', 'INT NOT NULL DEFAULT 1 AFTER quantity');
    ensureColumnExistsPhp($pdo, 'orders', 'custom_fields_json', 'LONGTEXT NULL AFTER workshop_notes');
    ensureColumnExistsPhp($pdo, 'orders', 'job_sheet_url', 'VARCHAR(500) NULL AFTER ai_output_image_url');
    ensureColumnExistsPhp($pdo, 'orders', 'delivery_status', "VARCHAR(30) NOT NULL DEFAULT 'pending' AFTER expected_delivery_date");
    ensureColumnExistsPhp($pdo, 'orders', 'delivered_qty', 'INT NOT NULL DEFAULT 0 AFTER delivery_status');
    ensureColumnExistsPhp($pdo, 'orders', 'delivery_notes', 'VARCHAR(255) NULL AFTER delivered_qty');
    ensureColumnExistsPhp($pdo, 'orders', 'delivery_updated_at', 'DATETIME NULL AFTER delivery_notes');
    ensureColumnExistsPhp($pdo, 'orders', 'incharge_name', 'VARCHAR(120) NULL AFTER production_place');
    ensureColumnExistsPhp($pdo, 'orders', 'report_order_no', 'VARCHAR(80) NULL AFTER incharge_name');
    ensureColumnExistsPhp($pdo, 'orders', 'report_order_date', 'DATE NULL AFTER report_order_no');
    ensureColumnExistsPhp($pdo, 'orders', 'delivery_hold_status', "VARCHAR(20) NOT NULL DEFAULT 'none' AFTER delivery_updated_at");
    ensureColumnExistsPhp($pdo, 'orders', 'process_details_note', 'VARCHAR(500) NULL AFTER delivery_hold_status');
    ensureColumnExistsPhp($pdo, 'orders', 'process_details_highlight', 'TINYINT(1) NOT NULL DEFAULT 0 AFTER process_details_note');

    // Allow custom Select Box values for leaf_type, priority, frame_section, door_thickness, etc.
    try {
        $ltCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'leaf_type'")->fetch();
        if ($ltCol && stripos((string)($ltCol['Type'] ?? ''), 'enum') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `leaf_type` VARCHAR(100) NOT NULL DEFAULT 'Single Leaf'");
        }
        $prCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'priority'")->fetch();
        if ($prCol && stripos((string)($prCol['Type'] ?? ''), 'enum') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `priority` VARCHAR(60) NOT NULL DEFAULT 'Normal'");
        }
        $fsCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'frame_section'")->fetch();
        if ($fsCol && stripos((string)($fsCol['Type'] ?? ''), 'varchar(60)') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `frame_section` VARCHAR(120) NOT NULL DEFAULT '5 x 3 inch'");
        }
        $dtCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'door_thickness'")->fetch();
        if ($dtCol && stripos((string)($dtCol['Type'] ?? ''), 'varchar(40)') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `door_thickness` VARCHAR(100) NOT NULL DEFAULT '1.75 inch (45mm)'");
        }
        $cpCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'carving_pattern'")->fetch();
        if ($cpCol && stripos((string)($cpCol['Type'] ?? ''), 'varchar(120)') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `carving_pattern` VARCHAR(255) NULL");
        }
        $hwCol = $pdo->query("SHOW COLUMNS FROM `orders` LIKE 'hardware'")->fetch();
        if ($hwCol && stripos((string)($hwCol['Type'] ?? ''), 'varchar(180)') !== false) {
            $pdo->exec("ALTER TABLE `orders` MODIFY COLUMN `hardware` VARCHAR(255) NULL");
        }
    } catch (Throwable $e) {
        // Ignore if orders table doesn't exist yet or permissions differ
    }

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS branches (
              id INT AUTO_INCREMENT PRIMARY KEY,
              name VARCHAR(120) NOT NULL UNIQUE,
              branch_code VARCHAR(40) NOT NULL DEFAULT \'\',
              order_prefix VARCHAR(30) NOT NULL,
              city VARCHAR(100) NOT NULL DEFAULT \'\',
              address VARCHAR(255) NOT NULL DEFAULT \'\',
              phone VARCHAR(30) NOT NULL DEFAULT \'\',
              manager_name VARCHAR(120) NOT NULL DEFAULT \'\',
              email VARCHAR(120) NOT NULL DEFAULT \'\',
              is_active TINYINT(1) NOT NULL DEFAULT 1,
              sort_order INT NOT NULL DEFAULT 0,
              created_by INT NULL,
              created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
              INDEX idx_branches_active (is_active),
              INDEX idx_branches_sort (sort_order)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        // Ignore
    }
    ensureColumnExistsPhp($pdo, 'branches', 'branch_code', "VARCHAR(40) NOT NULL DEFAULT '' AFTER name");
    ensureColumnExistsPhp($pdo, 'branches', 'city', "VARCHAR(100) NOT NULL DEFAULT '' AFTER order_prefix");
    ensureColumnExistsPhp($pdo, 'branches', 'manager_name', "VARCHAR(120) NOT NULL DEFAULT '' AFTER phone");
    ensureColumnExistsPhp($pdo, 'branches', 'email', "VARCHAR(120) NOT NULL DEFAULT '' AFTER manager_name");

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS master_settings (
              id INT PRIMARY KEY,
              order_form_fields_json LONGTEXT NOT NULL,
              select_masters_json LONGTEXT NOT NULL,
              gemini_api_key VARCHAR(255) NULL,
              price_unlock_code VARCHAR(80) NOT NULL DEFAULT \'ST2026\',
              updated_by INT NULL,
              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        // Ignore
    }
    ensureColumnExistsPhp($pdo, 'master_settings', 'price_unlock_code', "VARCHAR(80) NOT NULL DEFAULT '1234' AFTER gemini_api_key");
    ensureColumnExistsPhp($pdo, 'master_settings', 'firebase_service_account_json', 'LONGTEXT NULL AFTER price_unlock_code');
    ensureColumnExistsPhp($pdo, 'master_settings', 'firebase_project_id', 'VARCHAR(120) NULL AFTER firebase_service_account_json');
    ensureColumnExistsPhp($pdo, 'master_settings', 'fcm_enabled', 'TINYINT(1) NOT NULL DEFAULT 1 AFTER firebase_project_id');

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS order_jobs (
              id INT AUTO_INCREMENT PRIMARY KEY,
              order_id INT NOT NULL,
              job_index INT NOT NULL DEFAULT 1,
              job_code VARCHAR(60) NULL,
              woodwork_category VARCHAR(100) NOT NULL DEFAULT \'Door\',
              width_inches DECIMAL(8, 2) NOT NULL DEFAULT 36.00,
              height_inches DECIMAL(8, 2) NOT NULL DEFAULT 84.00,
              frame_section VARCHAR(120) NOT NULL DEFAULT \'5 x 3 inch\',
              door_thickness VARCHAR(100) NOT NULL DEFAULT \'1.75 inch (45mm)\',
              leaf_type VARCHAR(100) NOT NULL DEFAULT \'Single Leaf\',
              wood_species VARCHAR(120) NOT NULL DEFAULT \'Burma Teak\',
              carving_pattern VARCHAR(255) NULL,
              polish_shade VARCHAR(120) NOT NULL DEFAULT \'Natural Teak Matte\',
              hardware VARCHAR(255) NULL,
              quantity INT NOT NULL DEFAULT 1,
              job_status VARCHAR(20) NOT NULL DEFAULT \'pending\',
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
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        try {
            $pdo->exec(
                'CREATE TABLE IF NOT EXISTS order_jobs (
                  id INT AUTO_INCREMENT PRIMARY KEY,
                  order_id INT NOT NULL,
                  job_index INT NOT NULL DEFAULT 1,
                  job_code VARCHAR(60) NULL,
                  woodwork_category VARCHAR(100) NOT NULL DEFAULT \'Door\',
                  width_inches DECIMAL(8, 2) NOT NULL DEFAULT 36.00,
                  height_inches DECIMAL(8, 2) NOT NULL DEFAULT 84.00,
                  frame_section VARCHAR(120) NOT NULL DEFAULT \'5 x 3 inch\',
                  door_thickness VARCHAR(100) NOT NULL DEFAULT \'1.75 inch (45mm)\',
                  leaf_type VARCHAR(100) NOT NULL DEFAULT \'Single Leaf\',
                  wood_species VARCHAR(120) NOT NULL DEFAULT \'Burma Teak\',
                  carving_pattern VARCHAR(255) NULL,
                  polish_shade VARCHAR(120) NOT NULL DEFAULT \'Natural Teak Matte\',
                  hardware VARCHAR(255) NULL,
                  quantity INT NOT NULL DEFAULT 1,
                  job_status VARCHAR(20) NOT NULL DEFAULT \'pending\',
                  custom_notes TEXT NULL,
                  workshop_notes TEXT NULL,
                  custom_fields_json LONGTEXT NULL,
                  reference_design_ids TEXT NULL,
                  reference_elements TEXT NULL,
                  ai_output_image_url VARCHAR(500) NULL,
                  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  INDEX idx_order_jobs_order (order_id)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
            );
        } catch (Throwable $ignored) {
            // Ignore during initial seed
        }
    }
    ensureColumnExistsPhp($pdo, 'order_jobs', 'job_status', "VARCHAR(20) NOT NULL DEFAULT 'pending' AFTER quantity");

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS notifications (
              id INT AUTO_INCREMENT PRIMARY KEY,
              user_id INT NOT NULL,
              order_id INT NOT NULL,
              process_s_no TINYINT NULL,
              type VARCHAR(50) NOT NULL,
              title VARCHAR(180) NOT NULL,
              message TEXT NOT NULL,
              notify_for_date DATE NULL,
              is_read TINYINT(1) NOT NULL DEFAULT 0,
              created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
              UNIQUE KEY uniq_user_order_type_date (user_id, order_id, type, notify_for_date),
              INDEX idx_notif_user_read (user_id, is_read),
              INDEX idx_notif_order (order_id),
              CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
              CONSTRAINT fk_notif_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        // Ignore if already exists or during initial seed
    }
    ensureColumnExistsPhp($pdo, 'notifications', 'process_s_no', 'TINYINT NULL AFTER order_id');
    ensureColumnExistsPhp($pdo, 'notifications', 'fcm_sent_at', 'DATETIME NULL AFTER is_read');
    ensureColumnExistsPhp($pdo, 'notifications', 'fcm_status', 'VARCHAR(40) NULL AFTER fcm_sent_at');

    try {
        $pdo->exec(
            "CREATE TABLE IF NOT EXISTS fcm_device_tokens (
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
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci"
        );
    } catch (Throwable $e) {
        // Ignore if permissions differ
    }

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS order_process_steps (
              id INT AUTO_INCREMENT PRIMARY KEY,
              order_id INT NOT NULL,
              job_item_id INT NOT NULL DEFAULT 0,
              s_no TINYINT NOT NULL,
              process_name VARCHAR(150) NOT NULL,
              planning_date VARCHAR(40) NULL,
              planned_date_iso DATE NULL,
              actual_date VARCHAR(40) NULL,
              notify_enabled TINYINT(1) NOT NULL DEFAULT 0,
              notify_production TINYINT(1) NOT NULL DEFAULT 1,
              notify_owner TINYINT(1) NOT NULL DEFAULT 1,
              notify_message VARCHAR(255) NULL,
              completed_at DATETIME NULL,
              revert_reason VARCHAR(500) NULL,
              reverted_at DATETIME NULL,
              reverted_by INT NULL,
              is_readonly TINYINT(1) NOT NULL DEFAULT 0,
              updated_by INT NULL,
              notes VARCHAR(255) NULL,
              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
              UNIQUE KEY uniq_order_job_sno (order_id, job_item_id, s_no),
              INDEX idx_process_order (order_id),
              INDEX idx_process_job_item (job_item_id),
              INDEX idx_process_planned_iso (planned_date_iso),
              CONSTRAINT fk_process_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
              CONSTRAINT fk_process_user FOREIGN KEY (updated_by) REFERENCES users(id) ON DELETE SET NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        // Fallback without foreign keys if host MySQL engine/types differ
        try {
            $pdo->exec(
                'CREATE TABLE IF NOT EXISTS order_process_steps (
                  id INT AUTO_INCREMENT PRIMARY KEY,
                  order_id INT NOT NULL,
                  job_item_id INT NOT NULL DEFAULT 0,
                  s_no TINYINT NOT NULL,
                  process_name VARCHAR(150) NOT NULL,
                  planning_date VARCHAR(40) NULL,
                  planned_date_iso DATE NULL,
                  actual_date VARCHAR(40) NULL,
                  notify_enabled TINYINT(1) NOT NULL DEFAULT 0,
                  notify_production TINYINT(1) NOT NULL DEFAULT 1,
                  notify_owner TINYINT(1) NOT NULL DEFAULT 1,
                  notify_message VARCHAR(255) NULL,
                  completed_at DATETIME NULL,
                  revert_reason VARCHAR(500) NULL,
                  reverted_at DATETIME NULL,
                  reverted_by INT NULL,
                  is_readonly TINYINT(1) NOT NULL DEFAULT 0,
                  updated_by INT NULL,
                  notes VARCHAR(255) NULL,
                  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  UNIQUE KEY uniq_order_job_sno (order_id, job_item_id, s_no),
                  INDEX idx_process_order (order_id),
                  INDEX idx_process_job_item (job_item_id),
                  INDEX idx_process_planned_iso (planned_date_iso)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
            );
        } catch (Throwable $ignored) {
            // Ignore during initial seed before DB tables exist
        }
    }

    ensureColumnExistsPhp($pdo, 'order_process_steps', 'job_item_id', 'INT NOT NULL DEFAULT 0 AFTER order_id');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'planned_date_iso', 'DATE NULL AFTER planning_date');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'notify_enabled', 'TINYINT(1) NOT NULL DEFAULT 0 AFTER actual_date');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'notify_production', 'TINYINT(1) NOT NULL DEFAULT 1 AFTER notify_enabled');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'notify_owner', 'TINYINT(1) NOT NULL DEFAULT 1 AFTER notify_production');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'notify_message', 'VARCHAR(255) NULL AFTER notify_owner');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'completed_at', 'DATETIME NULL AFTER notify_message');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'revert_reason', 'VARCHAR(500) NULL AFTER completed_at');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'reverted_at', 'DATETIME NULL AFTER revert_reason');
    ensureColumnExistsPhp($pdo, 'order_process_steps', 'reverted_by', 'INT NULL AFTER reverted_at');

    // Safely migrate unique index from (order_id, s_no) -> (order_id, job_item_id, s_no)
    try {
        $idxStmt = $pdo->query("SHOW INDEX FROM order_process_steps WHERE Key_name = 'uniq_order_job_sno'");
        if (!$idxStmt->fetch()) {
            try {
                $pdo->exec('ALTER TABLE order_process_steps ADD INDEX idx_process_order (order_id)');
            } catch (Throwable $ignored) {
            }
            try {
                $pdo->exec('ALTER TABLE order_process_steps ADD INDEX idx_process_job_item (job_item_id)');
            } catch (Throwable $ignored) {
            }
            try {
                $pdo->exec('ALTER TABLE order_process_steps DROP INDEX uniq_order_sno');
            } catch (Throwable $ignored) {
            }
            $pdo->exec('ALTER TABLE order_process_steps ADD UNIQUE KEY uniq_order_job_sno (order_id, job_item_id, s_no)');
        }
    } catch (Throwable $ignored) {
        // Ignore if table not created yet
    }

    try {
        $pdo->exec(
            'CREATE TABLE IF NOT EXISTS order_scheduled_notifications (
              id INT AUTO_INCREMENT PRIMARY KEY,
              order_id INT NOT NULL,
              process_s_no TINYINT NULL,
              process_name VARCHAR(150) NULL,
              notify_date DATE NOT NULL,
              title VARCHAR(180) NOT NULL,
              message TEXT NOT NULL,
              send_to_production TINYINT(1) NOT NULL DEFAULT 1,
              send_to_owner TINYINT(1) NOT NULL DEFAULT 1,
              created_by INT NULL,
              is_sent TINYINT(1) NOT NULL DEFAULT 0,
              sent_at DATETIME NULL,
              created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
              INDEX idx_sched_notif_order (order_id),
              INDEX idx_sched_notif_date (notify_date, is_sent),
              CONSTRAINT fk_sched_notif_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
              CONSTRAINT fk_sched_notif_creator FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
        );
    } catch (Throwable $e) {
        try {
            $pdo->exec(
                'CREATE TABLE IF NOT EXISTS order_scheduled_notifications (
                  id INT AUTO_INCREMENT PRIMARY KEY,
                  order_id INT NOT NULL,
                  process_s_no TINYINT NULL,
                  process_name VARCHAR(150) NULL,
                  notify_date DATE NOT NULL,
                  title VARCHAR(180) NOT NULL,
                  message TEXT NOT NULL,
                  send_to_production TINYINT(1) NOT NULL DEFAULT 1,
                  send_to_owner TINYINT(1) NOT NULL DEFAULT 1,
                  created_by INT NULL,
                  is_sent TINYINT(1) NOT NULL DEFAULT 0,
                  sent_at DATETIME NULL,
                  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                  INDEX idx_sched_notif_order (order_id),
                  INDEX idx_sched_notif_date (notify_date, is_sent)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci'
            );
        } catch (Throwable $ignored) {
            // Ignore during initial seed
        }
    }
}

function jsonResponse($data, int $status = 200): void {
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    exit;
}

function getJsonBody(): array {
    $raw = file_get_contents('php://input');
    if (!$raw) return [];
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : [];
}

function parseJsonField($val, $fallback = []) {
    if (is_array($val)) return $val;
    if (!$val) return $fallback;
    $decoded = json_decode((string)$val, true);
    return is_array($decoded) ? $decoded : $fallback;
}

function attachAiStyleGuideMetaPhp(array $record): array {
    $imgUrl = trim((string)($record['ai_output_image_url'] ?? ''));
    if ($imgUrl === '') return $record;

    $base = basename(parse_url($imgUrl, PHP_URL_PATH) ?: '');
    if ($base === '' || !preg_match('/^[a-zA-Z0-9._-]+\.png$/i', $base)) {
        return $record;
    }

    $aiDir = dirname(__DIR__) . DIRECTORY_SEPARATOR . 'uploads' . DIRECTORY_SEPARATOR . 'ai-outputs';
    $metaFile = preg_replace('/\.png$/i', '-meta.json', $base);
    $metaPath = $aiDir . DIRECTORY_SEPARATOR . $metaFile;
    if (is_file($metaPath)) {
        $raw = @file_get_contents($metaPath);
        $meta = $raw ? json_decode($raw, true) : null;
        if (is_array($meta)) {
            if (!empty($meta['element_regions']) && is_array($meta['element_regions'])) {
                $record['element_regions'] = $meta['element_regions'];
            }
            if (!empty($meta['element_breakdown']) && is_array($meta['element_breakdown'])) {
                $record['element_breakdown'] = $meta['element_breakdown'];
            }
            if (isset($meta['output_aspect']) && is_numeric($meta['output_aspect'])) {
                $record['output_aspect'] = (float)$meta['output_aspect'];
            }
            if (!empty($meta['ai_guide_image_url'])) {
                $record['ai_guide_image_url'] = (string)$meta['ai_guide_image_url'];
            }
        }
    }

    if (empty($record['ai_guide_image_url'])) {
        $guideFile = preg_replace('/\.png$/i', '-guide.png', $base);
        if (is_file($aiDir . DIRECTORY_SEPARATOR . $guideFile)) {
            $record['ai_guide_image_url'] = '/uploads/ai-outputs/' . $guideFile;
        }
    }

    return $record;
}

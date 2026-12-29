<?php

require_once __DIR__ . '/categories.php';
require_once __DIR__ . '/../helpers/firebase_fcm.php';

function getDefaultSelectMastersPhp(): array {
    return [
        'frame_sections' => DEFAULT_FRAME_SECTIONS,
        'door_thicknesses' => DEFAULT_DOOR_THICKNESSES,
        'leaf_types' => DEFAULT_LEAF_TYPES,
        'wood_species' => array_values(array_map(fn($w) => (string)$w['name'], WOOD_SPECIES)),
        'polish_shades' => array_values(array_map(fn($p) => (string)$p['name'], POLISH_SHADES)),
        'priorities' => DEFAULT_PRIORITIES,
        'production_places' => [],
    ];
}

function getDefaultOrderFormFieldsPhp(): array {
    return [
        [
            'field_key' => 'woodwork_category',
            'label' => 'Woodwork Type',
            'field_type' => 'select',
            'options_key' => 'categories',
            'options' => [],
            'default_value' => 'Door',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 1,
        ],
        [
            'field_key' => 'width_inches',
            'label' => 'Width (inches)',
            'field_type' => 'number',
            'options_key' => '',
            'options' => [],
            'default_value' => '42',
            'placeholder' => 'e.g. 42',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 2,
        ],
        [
            'field_key' => 'height_inches',
            'label' => 'Height (inches)',
            'field_type' => 'number',
            'options_key' => '',
            'options' => [],
            'default_value' => '84',
            'placeholder' => 'e.g. 84',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 3,
        ],
        [
            'field_key' => 'frame_section',
            'label' => 'Frame Section',
            'field_type' => 'select',
            'options_key' => 'frame_sections',
            'options' => [],
            'default_value' => '5 x 3.5 inch',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 4,
        ],
        [
            'field_key' => 'door_thickness',
            'label' => 'Door Thickness',
            'field_type' => 'select',
            'options_key' => 'door_thicknesses',
            'options' => [],
            'default_value' => '1.75 inch (45mm)',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 5,
        ],
        [
            'field_key' => 'leaf_type',
            'label' => 'Leaf Type',
            'field_type' => 'select',
            'options_key' => 'leaf_types',
            'options' => [],
            'default_value' => 'Double Leaf',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 6,
        ],
        [
            'field_key' => 'wood_species',
            'label' => 'Wood Species',
            'field_type' => 'select',
            'options_key' => 'wood_species',
            'options' => [],
            'default_value' => 'Burma Teak',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 7,
        ],
        [
            'field_key' => 'polish_shade',
            'label' => 'Color / Polish Shade',
            'field_type' => 'select',
            'options_key' => 'polish_shades',
            'options' => [],
            'default_value' => 'Natural Teak Matte',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 8,
        ],
        [
            'field_key' => 'carving_pattern',
            'label' => 'Carving Pattern',
            'field_type' => 'text',
            'options_key' => '',
            'options' => [],
            'default_value' => 'Royal Lotus & Pillar Carving',
            'placeholder' => 'e.g. Chettinad Lotus / Plain',
            'is_required' => false,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 9,
        ],
        [
            'field_key' => 'hardware',
            'label' => 'Hardware & Cutouts',
            'field_type' => 'text',
            'options_key' => '',
            'options' => [],
            'default_value' => 'Antique Brass Handles & Mortise Lock',
            'placeholder' => 'Handles, locks, hinges...',
            'is_required' => false,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 10,
        ],
        [
            'field_key' => 'quantity',
            'label' => 'Qty',
            'field_type' => 'number',
            'options_key' => '',
            'options' => [],
            'default_value' => '1',
            'placeholder' => '1',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 11,
        ],
        [
            'field_key' => 'custom_notes',
            'label' => 'Custom / Workshop Notes',
            'field_type' => 'textarea',
            'options_key' => '',
            'options' => [],
            'default_value' => '',
            'placeholder' => 'Special notes for workshop...',
            'is_required' => false,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'job',
            'show_in_workshop' => true,
            'sort_order' => 12,
        ],
        [
            'field_key' => 'priority',
            'label' => 'Priority',
            'field_type' => 'select',
            'options_key' => 'priorities',
            'options' => [],
            'default_value' => 'Normal',
            'placeholder' => '',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'order',
            'show_in_workshop' => true,
            'sort_order' => 13,
        ],
        [
            'field_key' => 'production_place',
            'label' => 'Production Place (Optional)',
            'field_type' => 'text',
            'options_key' => 'production_places',
            'options' => [],
            'default_value' => '',
            'placeholder' => 'e.g. Workshop Bay 2 / Timber Unit',
            'is_required' => false,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'order',
            'show_in_workshop' => true,
            'sort_order' => 14,
        ],
        [
            'field_key' => 'branch_id',
            'label' => 'Branch & Order ID Prefix',
            'field_type' => 'select',
            'options_key' => 'branches',
            'options' => [],
            'default_value' => 'Main Branch',
            'placeholder' => 'Select Branch',
            'is_required' => true,
            'is_active' => true,
            'is_system' => true,
            'scope' => 'order',
            'show_in_workshop' => true,
            'sort_order' => 15,
        ],
    ];
}

function ensureMasterSettingsAndBranchesPhp(PDO $pdo): void {
    static $initialized = false;
    if ($initialized) {
        return;
    }

    ensureAppSchemaPhp($pdo);
    ensureWoodenCategoriesTable($pdo);

    $branchCount = (int)$pdo->query('SELECT COUNT(*) FROM branches')->fetchColumn();
    if ($branchCount === 0) {
        $pdo->prepare(
            'INSERT IGNORE INTO branches (name, branch_code, order_prefix, city, address, phone, manager_name, email, is_active, sort_order)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, 1)'
        )->execute(['Main Branch', 'MAIN', 'SUW', '', '', '', '', '']);
    }

    $msCount = (int)$pdo->query('SELECT COUNT(*) FROM master_settings WHERE id = 1')->fetchColumn();
    if ($msCount === 0) {
        $pdo->prepare(
            'INSERT INTO master_settings (id, order_form_fields_json, select_masters_json, gemini_api_key)
             VALUES (1, ?, ?, NULL)'
        )->execute([
            json_encode(getDefaultOrderFormFieldsPhp(), JSON_UNESCAPED_UNICODE),
            json_encode(getDefaultSelectMastersPhp(), JSON_UNESCAPED_UNICODE),
        ]);

        // On first Master Settings upgrade, ensure 'Window' exists in wooden_categories so multi-job Door + Window works immediately
        try {
            $winChk = $pdo->prepare("SELECT id FROM wooden_categories WHERE LOWER(TRIM(name)) = 'window' LIMIT 1");
            $winChk->execute();
            if (!$winChk->fetch()) {
                $pdo->prepare(
                    'INSERT IGNORE INTO wooden_categories (name, description, is_active, sort_order)
                     VALUES (?, ?, 1, 2)'
                )->execute(['Window', 'Wooden window frames, shutters & ventilators']);
            }
        } catch (Throwable $e) {
            // Ignore
        }
    }

    $initialized = true;
}

function normalizeBranchOrderPrefixPhp(string $prefix): string {
    $clean = strtoupper(trim($prefix));
    $clean = preg_replace('/[^A-Z0-9_-]/', '', $clean);
    return substr((string)$clean, 0, 20);
}

function sanitizeSelectMastersPhp($raw): array {
    $defaults = getDefaultSelectMastersPhp();
    if (!is_array($raw)) {
        return $defaults;
    }

    $out = [];
    foreach ($defaults as $key => $defList) {
        $items = $raw[$key] ?? $defList;
        $cleanList = [];
        if (is_array($items)) {
            foreach ($items as $val) {
                $s = trim((string)$val);
                if ($s !== '' && !in_array($s, $cleanList, true)) {
                    $cleanList[] = $s;
                }
            }
        }
        // Keep core required dropdowns non-empty except production_places (optional list)
        if (empty($cleanList) && $key !== 'production_places') {
            $cleanList = $defList;
        }
        $out[$key] = $cleanList;
    }

    // Preserve any additional custom master lists created by client
    foreach ($raw as $key => $items) {
        $k = preg_replace('/[^a-zA-Z0-9_]/', '_', trim((string)$key));
        if ($k === '' || array_key_exists($k, $out)) {
            continue;
        }
        $cleanList = [];
        if (is_array($items)) {
            foreach ($items as $val) {
                $s = trim((string)$val);
                if ($s !== '' && !in_array($s, $cleanList, true)) {
                    $cleanList[] = $s;
                }
            }
        }
        $out[$k] = $cleanList;
    }

    return $out;
}

function sanitizeOrderFormFieldsPhp($raw, array $selectMasters): array {
    $defaults = getDefaultOrderFormFieldsPhp();
    if (!is_array($raw) || empty($raw)) {
        return $defaults;
    }

    $defaultByKey = [];
    foreach ($defaults as $df) {
        $defaultByKey[$df['field_key']] = $df;
    }

    $allowedTypes = ['text', 'number', 'textarea', 'select', 'date'];
    $allowedScopes = ['job', 'order'];
    $clean = [];
    $seenKeys = [];

    foreach ($raw as $idx => $item) {
        if (!is_array($item)) continue;
        $rawKey = trim((string)($item['field_key'] ?? ''));
        $label = trim((string)($item['label'] ?? ''));
        if ($label === '' && $rawKey === '') continue;

        if ($rawKey === '') {
            $slug = strtolower(preg_replace('/[^a-zA-Z0-9]+/', '_', $label));
            $slug = trim((string)$slug, '_');
            $rawKey = 'custom_' . ($slug !== '' ? substr($slug, 0, 28) : 'field') . '_' . substr(md5($label . $idx), 0, 4);
        } else {
            $rawKey = preg_replace('/[^a-zA-Z0-9_]/', '_', $rawKey);
        }
        if ($rawKey === '' || isset($seenKeys[$rawKey])) {
            continue;
        }
        $seenKeys[$rawKey] = true;

        $sysDef = $defaultByKey[$rawKey] ?? null;
        $isSystem = $sysDef !== null || !empty($item['is_system']);
        if ($label === '' && $sysDef !== null) {
            $label = (string)$sysDef['label'];
        }
        if ($label === '') continue;

        $fieldType = strtolower(trim((string)($item['field_type'] ?? ($sysDef['field_type'] ?? 'text'))));
        if (!in_array($fieldType, $allowedTypes, true)) {
            $fieldType = $sysDef['field_type'] ?? 'text';
        }

        $scope = strtolower(trim((string)($item['scope'] ?? ($sysDef['scope'] ?? 'job'))));
        if (!in_array($scope, $allowedScopes, true)) {
            $scope = $sysDef['scope'] ?? 'job';
        }

        $optionsKey = trim((string)($item['options_key'] ?? ($sysDef['options_key'] ?? '')));
        $options = [];
        if (is_array($item['options'] ?? null)) {
            foreach ($item['options'] as $opt) {
                $o = trim((string)$opt);
                if ($o !== '' && !in_array($o, $options, true)) {
                    $options[] = $o;
                }
            }
        }
        // If linked to a select_master and custom inline options were provided, keep select_masters synced unless it's categories
        $clean[] = [
            'field_key' => $rawKey,
            'label' => $label,
            'field_type' => $fieldType,
            'options_key' => $optionsKey,
            'options' => $options,
            'default_value' => trim((string)($item['default_value'] ?? ($sysDef['default_value'] ?? ''))),
            'placeholder' => trim((string)($item['placeholder'] ?? ($sysDef['placeholder'] ?? ''))),
            'is_required' => array_key_exists('is_required', $item) ? !empty($item['is_required']) : (bool)($sysDef['is_required'] ?? false),
            'is_active' => array_key_exists('is_active', $item) ? !empty($item['is_active']) : true,
            'is_system' => $isSystem,
            'scope' => $scope,
            'show_in_workshop' => array_key_exists('show_in_workshop', $item) ? !empty($item['show_in_workshop']) : (bool)($sysDef['show_in_workshop'] ?? true),
            'sort_order' => isset($item['sort_order']) ? (int)$item['sort_order'] : ($idx + 1),
        ];
    }

    // Ensure every core system field remains represented (preserving sort order)
    foreach ($defaults as $sysKey => $sysField) {
        if (!isset($seenKeys[$sysField['field_key']])) {
            $clean[] = $sysField;
        }
    }

    usort($clean, fn($a, $b) => ((int)$a['sort_order']) <=> ((int)$b['sort_order']));
    foreach ($clean as $i => &$f) {
        $f['sort_order'] = $i + 1;
    }
    unset($f);

    return $clean;
}

function getBranchesListPhp(PDO $pdo, bool $includeInactive = false): array {
    ensureMasterSettingsAndBranchesPhp($pdo);
    $sql = 'SELECT b.*, (SELECT COUNT(*) FROM orders o WHERE o.branch_id = b.id) AS order_count FROM branches b';
    if (!$includeInactive) {
        $sql .= ' WHERE b.is_active = 1';
    }
    $sql .= ' ORDER BY b.sort_order ASC, b.id ASC';
    $rows = $pdo->query($sql)->fetchAll();
    foreach ($rows as &$r) {
        $r['id'] = (int)$r['id'];
        $r['is_active'] = (int)$r['is_active'];
        $r['sort_order'] = (int)$r['sort_order'];
        $r['order_count'] = (int)$r['order_count'];
    }
    unset($r);
    return $rows;
}

function getEffectiveGeminiApiKeyPhp(?PDO $pdo = null): string {
    if (defined('GEMINI_API_KEY') && trim((string)GEMINI_API_KEY) !== '') {
        return trim((string)GEMINI_API_KEY);
    }
    $env = getenv('GEMINI_API_KEY');
    if ($env && trim((string)$env) !== '') {
        return trim((string)$env);
    }
    if ($pdo !== null) {
        try {
            ensureMasterSettingsAndBranchesPhp($pdo);
            $val = $pdo->query('SELECT gemini_api_key FROM master_settings WHERE id = 1 LIMIT 1')->fetchColumn();
            if ($val && trim((string)$val) !== '') {
                return trim((string)$val);
            }
        } catch (Throwable $e) {
            // Ignore
        }
    }
    return '';
}

function getMasterSettingsPhp(PDO $pdo, bool $includeInactiveBranches = false, bool $isAdminOrOwner = false): array {
    ensureMasterSettingsAndBranchesPhp($pdo);
    $row = $pdo->query('SELECT * FROM master_settings WHERE id = 1 LIMIT 1')->fetch();

    $selectMasters = sanitizeSelectMastersPhp(
        parseJsonField($row['select_masters_json'] ?? null, getDefaultSelectMastersPhp())
    );
    $rawFields = parseJsonField($row['order_form_fields_json'] ?? null, getDefaultOrderFormFieldsPhp());
    $fields = sanitizeOrderFormFieldsPhp($rawFields, $selectMasters);

    $activeCategories = getActiveWoodenCategoryNames($pdo);
    $branches = getBranchesListPhp($pdo, $includeInactiveBranches);
    $activeBranchNames = array_values(array_map(
        fn($b) => (string)$b['name'],
        array_filter($branches, fn($b) => !empty($b['is_active']))
    ));

    // Resolve options on every field cleanly for Flutter/Web clients
    foreach ($fields as &$f) {
        $optKey = (string)($f['options_key'] ?? '');
        if ($optKey === 'categories') {
            $f['options'] = $activeCategories;
        } elseif ($optKey === 'branches') {
            $f['options'] = $activeBranchNames;
        } elseif ($optKey !== '' && isset($selectMasters[$optKey]) && is_array($selectMasters[$optKey])) {
            if ($f['field_key'] === 'production_place') {
                // Only force select options if user switched production_place to select or populated options
                if ($f['field_type'] === 'select' || !empty($selectMasters[$optKey])) {
                    $f['options'] = $selectMasters[$optKey];
                }
            } else {
                $f['options'] = $selectMasters[$optKey];
            }
        }
        // Ensure select fields always have default_value valid if options non-empty
        if ($f['field_type'] === 'select' && !empty($f['options'])) {
            if ($f['default_value'] === '' || !in_array($f['default_value'], $f['options'], true)) {
                $f['default_value'] = (string)$f['options'][0];
            }
        }
    }
    unset($f);

    $effectiveKey = getEffectiveGeminiApiKeyPhp($pdo);
    $dbKey = trim((string)($row['gemini_api_key'] ?? ''));

    $result = [
        'branches' => $branches,
        'categories' => $activeCategories,
        'select_masters' => $selectMasters,
        'order_form_fields' => $fields,
        'has_gemini_api_key' => $effectiveKey !== '',
        'updated_at' => $row['updated_at'] ?? null,
    ];

    if ($isAdminOrOwner) {
        $result['gemini_key_source'] = (defined('GEMINI_API_KEY') && trim((string)GEMINI_API_KEY) !== '')
            ? 'config'
            : ($dbKey !== '' ? 'database' : 'none');
        $result['gemini_api_key_masked'] = $effectiveKey !== ''
            ? (substr($effectiveKey, 0, 6) . '••••' . substr($effectiveKey, -4))
            : '';
        $storedCode = trim((string)($row['price_unlock_code'] ?? 'ST2026'));
        $result['has_price_unlock_code'] = true;
        $result['is_price_code_default'] = ($storedCode === '' || $storedCode === '1234' || $storedCode === 'ST2026');

        $fcmCfg = loadFirebaseConfigPhp($pdo, true);
        $fcmSa = $fcmCfg['service_account'] ?? null;
        $result['firebase_configured'] = !empty($fcmCfg['configured']);
        $result['firebase_source'] = (string)($fcmCfg['source'] ?? 'none');
        $result['firebase_project_id'] = is_array($fcmSa) ? (string)$fcmSa['project_id'] : trim((string)($row['firebase_project_id'] ?? ''));
        $result['firebase_client_email'] = is_array($fcmSa) ? (string)$fcmSa['client_email'] : '';
        $result['fcm_enabled'] = !empty($fcmCfg['enabled']);
        $result['fcm_devices'] = getFcmDeviceStatsPhp($pdo);
    }

    return $result;
}

function normalizeOptionComparePhp(string $val): string {
    $trimmed = trim($val);
    return function_exists('mb_strtolower') ? mb_strtolower($trimmed, 'UTF-8') : strtolower($trimmed);
}

function isValidMasterSelectOptionValuePhp(string $val): bool {
    $trimmed = trim($val);
    if ($trimmed === '') return false;
    $len = function_exists('mb_strlen') ? mb_strlen($trimmed, 'UTF-8') : strlen($trimmed);
    if ($len > 120) return false;
    $low = normalizeOptionComparePhp($trimmed);
    return !in_array($low, ['-', 'null', 'none', 'n/a', 'other', '__other__'], true);
}

function appendUniqueOptionCaseInsensitivePhp(array &$list, string $value): bool {
    $trimmed = trim($value);
    if (!isValidMasterSelectOptionValuePhp($trimmed)) return false;
    $target = normalizeOptionComparePhp($trimmed);
    foreach ($list as $existing) {
        if (normalizeOptionComparePhp((string)$existing) === $target) {
            return false;
        }
    }
    $list[] = $trimmed;
    return true;
}

function ensureWoodenCategoryValuePhp(PDO $pdo, string $name, ?int $userId = null): bool {
    $trimmed = trim($name);
    if (!isValidMasterSelectOptionValuePhp($trimmed)) return false;
    $trimmed = function_exists('mb_substr') ? mb_substr($trimmed, 0, 100, 'UTF-8') : substr($trimmed, 0, 100);
    ensureWoodenCategoriesTable($pdo);

    $chk = $pdo->prepare('SELECT id, is_active FROM wooden_categories WHERE LOWER(TRIM(name)) = LOWER(?) LIMIT 1');
    $chk->execute([$trimmed]);
    $existing = $chk->fetch();
    if ($existing) {
        if (empty($existing['is_active'])) {
            $pdo->prepare('UPDATE wooden_categories SET is_active = 1 WHERE id = ?')->execute([(int)$existing['id']]);
            return true;
        }
        return false;
    }

    $maxOrder = (int)$pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM wooden_categories')->fetchColumn();
    $ins = $pdo->prepare(
        'INSERT INTO wooden_categories (name, description, is_active, sort_order, created_by) VALUES (?, ?, 1, ?, ?)'
    );
    $ins->execute([$trimmed, 'Added from Order Form', $maxOrder + 1, $userId ?: null]);
    return true;
}

function ensureBranchByNamePhp(PDO $pdo, string $name, string $requestedPrefix = '', ?int $userId = null): ?array {
    $trimmed = trim($name);
    if (!isValidMasterSelectOptionValuePhp($trimmed)) return null;
    $trimmed = function_exists('mb_substr') ? mb_substr($trimmed, 0, 120, 'UTF-8') : substr($trimmed, 0, 120);
    ensureMasterSettingsAndBranchesPhp($pdo);

    $chk = $pdo->prepare('SELECT id, name, order_prefix, is_active FROM branches WHERE LOWER(TRIM(name)) = LOWER(?) LIMIT 1');
    $chk->execute([$trimmed]);
    $existing = $chk->fetch();
    if ($existing) {
        if (empty($existing['is_active'])) {
            $pdo->prepare('UPDATE branches SET is_active = 1 WHERE id = ?')->execute([(int)$existing['id']]);
            $existing['is_active'] = 1;
        }
        return $existing;
    }

    $basePrefix = normalizeBranchOrderPrefixPhp($requestedPrefix);
    if ($basePrefix === '') {
        $ascii = strtoupper((string)preg_replace('/[^A-Za-z0-9]/', '', $trimmed));
        $basePrefix = substr($ascii, 0, 3);
        if (strlen($basePrefix) < 2) {
            $basePrefix = 'BR';
        }
    }

    $prefix = $basePrefix;
    $suffix = 2;
    $pfxChk = $pdo->prepare('SELECT id FROM branches WHERE UPPER(TRIM(order_prefix)) = ? LIMIT 1');
    while (true) {
        $pfxChk->execute([$prefix]);
        if (!$pfxChk->fetch()) break;
        $prefix = substr($basePrefix, 0, 16) . $suffix;
        $suffix++;
    }

    $maxOrder = (int)$pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM branches')->fetchColumn();
    $ins = $pdo->prepare(
        'INSERT INTO branches (name, branch_code, order_prefix, city, address, phone, manager_name, email, is_active, sort_order, created_by)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)'
    );
    $ins->execute([$trimmed, $prefix, $prefix, '', '', '', '', '', $maxOrder + 1, $userId ?: null]);
    $newId = (int)$pdo->lastInsertId();

    $get = $pdo->prepare('SELECT id, name, order_prefix, is_active FROM branches WHERE id = ? LIMIT 1');
    $get->execute([$newId]);
    return $get->fetch() ?: null;
}

function addSingleMasterSelectOptionPhp(PDO $pdo, string $fieldKey, string $value, ?int $userId = null, string $branchPrefix = ''): array {
    ensureMasterSettingsAndBranchesPhp($pdo);
    $trimmedVal = trim($value);
    $key = trim($fieldKey);

    if ($key === 'woodwork_category' || $key === 'categories' || $key === 'woodwork_categories') {
        $added = ensureWoodenCategoryValuePhp($pdo, $trimmedVal, $userId);
        return ['added' => $added, 'value' => $trimmedVal];
    }
    if ($key === 'branch_id' || $key === 'branches') {
        $existingChk = $pdo->prepare('SELECT id FROM branches WHERE LOWER(TRIM(name)) = LOWER(?) LIMIT 1');
        $existingChk->execute([$trimmedVal]);
        $alreadyExisted = (bool)$existingChk->fetch();
        $branch = ensureBranchByNamePhp($pdo, $trimmedVal, $branchPrefix, $userId);
        return [
            'added' => !$alreadyExisted && $branch !== null,
            'value' => $branch ? (string)$branch['name'] : $trimmedVal,
            'branch' => $branch,
        ];
    }

    $row = $pdo->query('SELECT order_form_fields_json, select_masters_json FROM master_settings WHERE id = 1 LIMIT 1')->fetch();
    $selectMasters = sanitizeSelectMastersPhp(
        parseJsonField($row['select_masters_json'] ?? null, getDefaultSelectMastersPhp())
    );
    $orderFormFields = sanitizeOrderFormFieldsPhp(
        parseJsonField($row['order_form_fields_json'] ?? null, getDefaultOrderFormFieldsPhp()),
        $selectMasters
    );

    $builtinKeyToMaster = [
        'frame_section' => 'frame_sections',
        'door_thickness' => 'door_thicknesses',
        'leaf_type' => 'leaf_types',
        'wood_species' => 'wood_species',
        'polish_shade' => 'polish_shades',
        'priority' => 'priorities',
        'production_place' => 'production_places',
    ];

    $changed = false;
    if (isset($builtinKeyToMaster[$key])) {
        $masterKey = $builtinKeyToMaster[$key];
        if (!isset($selectMasters[$masterKey]) || !is_array($selectMasters[$masterKey])) {
            $selectMasters[$masterKey] = [];
        }
        $changed = appendUniqueOptionCaseInsensitivePhp($selectMasters[$masterKey], $trimmedVal);
    } elseif (array_key_exists($key, $selectMasters)) {
        $changed = appendUniqueOptionCaseInsensitivePhp($selectMasters[$key], $trimmedVal);
    } else {
        foreach ($orderFormFields as &$f) {
            if ((string)($f['field_key'] ?? '') !== $key) continue;
            if (strtolower((string)($f['field_type'] ?? '')) !== 'select') break;
            $optKey = trim((string)($f['options_key'] ?? ''));
            if ($optKey === 'categories') {
                $added = ensureWoodenCategoryValuePhp($pdo, $trimmedVal, $userId);
                return ['added' => $added, 'value' => $trimmedVal];
            } elseif ($optKey !== '' && $optKey !== 'branches') {
                if (!isset($selectMasters[$optKey]) || !is_array($selectMasters[$optKey])) {
                    $selectMasters[$optKey] = [];
                }
                $changed = appendUniqueOptionCaseInsensitivePhp($selectMasters[$optKey], $trimmedVal);
            } else {
                if (!isset($f['options']) || !is_array($f['options'])) {
                    $f['options'] = [];
                }
                $changed = appendUniqueOptionCaseInsensitivePhp($f['options'], $trimmedVal);
            }
            break;
        }
        unset($f);
    }

    if ($changed) {
        $pdo->prepare(
            'UPDATE master_settings SET order_form_fields_json = ?, select_masters_json = ?, updated_by = ? WHERE id = 1'
        )->execute([
            json_encode($orderFormFields, JSON_UNESCAPED_UNICODE),
            json_encode($selectMasters, JSON_UNESCAPED_UNICODE),
            $userId ?: null,
        ]);
    }

    return ['added' => $changed, 'value' => $trimmedVal];
}

function registerMasterSelectValuesFromOrderPhp(
    PDO $pdo,
    array $normalizedJobs,
    array $body,
    array $orderCustomFields,
    ?int $userId = null
): array {
    ensureMasterSettingsAndBranchesPhp($pdo);
    $row = $pdo->query('SELECT order_form_fields_json, select_masters_json FROM master_settings WHERE id = 1 LIMIT 1')->fetch();
    $selectMasters = sanitizeSelectMastersPhp(
        parseJsonField($row['select_masters_json'] ?? null, getDefaultSelectMastersPhp())
    );
    $orderFormFields = sanitizeOrderFormFieldsPhp(
        parseJsonField($row['order_form_fields_json'] ?? null, getDefaultOrderFormFieldsPhp()),
        $selectMasters
    );

    $fieldIdxByKey = [];
    $fieldIdxByLabel = [];
    foreach ($orderFormFields as $idx => $f) {
        $fk = trim((string)($f['field_key'] ?? ''));
        if ($fk !== '') {
            $fieldIdxByKey[$fk] = $idx;
        }
        $lbl = normalizeOptionComparePhp((string)($f['label'] ?? ''));
        if ($lbl !== '' && !isset($fieldIdxByLabel[$lbl])) {
            $fieldIdxByLabel[$lbl] = $idx;
        }
    }

    $isFieldSelectActive = function (string $key) use ($orderFormFields, $fieldIdxByKey): bool {
        if (!isset($fieldIdxByKey[$key])) return true;
        $f = $orderFormFields[$fieldIdxByKey[$key]];
        return !empty($f['is_active']) && strtolower((string)($f['field_type'] ?? '')) === 'select';
    };

    $added = [];
    $masterChanged = false;

    $addForMasterKey = function (string $fieldKey, string $masterKey, string $val) use (&$selectMasters, &$masterChanged, &$added, $orderFormFields, $fieldIdxByKey): void {
        if (!isset($selectMasters[$masterKey]) || !is_array($selectMasters[$masterKey])) {
            $selectMasters[$masterKey] = [];
        }
        if (appendUniqueOptionCaseInsensitivePhp($selectMasters[$masterKey], $val)) {
            $masterChanged = true;
            $lbl = isset($fieldIdxByKey[$fieldKey]) ? (string)$orderFormFields[$fieldIdxByKey[$fieldKey]]['label'] : $fieldKey;
            $added[] = ['field_key' => $fieldKey, 'label' => $lbl, 'value' => trim($val)];
        }
    };

    $builtinJobSelects = [
        'frame_section' => 'frame_sections',
        'door_thickness' => 'door_thicknesses',
        'leaf_type' => 'leaf_types',
        'wood_species' => 'wood_species',
        'polish_shade' => 'polish_shades',
    ];

    $processCustomEntries = function (array $entries) use (
        $pdo,
        $userId,
        &$orderFormFields,
        &$selectMasters,
        &$masterChanged,
        &$added,
        $fieldIdxByKey,
        $fieldIdxByLabel
    ): void {
        foreach ($entries as $cf) {
            if (!is_array($cf)) continue;
            $val = trim((string)($cf['value'] ?? ''));
            if (!isValidMasterSelectOptionValuePhp($val)) continue;

            $fk = trim((string)($cf['field_key'] ?? ''));
            $idx = null;
            if ($fk !== '' && isset($fieldIdxByKey[$fk])) {
                $idx = $fieldIdxByKey[$fk];
            } else {
                $lblNorm = normalizeOptionComparePhp((string)($cf['label'] ?? ''));
                if ($lblNorm !== '' && isset($fieldIdxByLabel[$lblNorm])) {
                    $idx = $fieldIdxByLabel[$lblNorm];
                }
            }
            if ($idx === null) continue;

            $fieldDef = $orderFormFields[$idx];
            if (empty($fieldDef['is_active']) || strtolower((string)($fieldDef['field_type'] ?? '')) !== 'select') {
                continue;
            }

            $optKey = trim((string)($fieldDef['options_key'] ?? ''));
            $resolvedKey = (string)$fieldDef['field_key'];
            $resolvedLabel = (string)$fieldDef['label'];

            if ($optKey === 'categories') {
                if (ensureWoodenCategoryValuePhp($pdo, $val, $userId)) {
                    $added[] = ['field_key' => $resolvedKey, 'label' => $resolvedLabel, 'value' => $val];
                }
            } elseif ($optKey !== '' && $optKey !== 'branches') {
                if (!isset($selectMasters[$optKey]) || !is_array($selectMasters[$optKey])) {
                    $selectMasters[$optKey] = [];
                }
                if (appendUniqueOptionCaseInsensitivePhp($selectMasters[$optKey], $val)) {
                    $masterChanged = true;
                    $added[] = ['field_key' => $resolvedKey, 'label' => $resolvedLabel, 'value' => $val];
                }
            } else {
                if (!isset($orderFormFields[$idx]['options']) || !is_array($orderFormFields[$idx]['options'])) {
                    $orderFormFields[$idx]['options'] = [];
                }
                if (appendUniqueOptionCaseInsensitivePhp($orderFormFields[$idx]['options'], $val)) {
                    $masterChanged = true;
                    $added[] = ['field_key' => $resolvedKey, 'label' => $resolvedLabel, 'value' => $val];
                }
            }
        }
    };

    foreach ($normalizedJobs as $nj) {
        if (!is_array($nj)) continue;

        $catVal = trim((string)($nj['woodwork_category'] ?? ''));
        if ($isFieldSelectActive('woodwork_category') && isValidMasterSelectOptionValuePhp($catVal)) {
            if (ensureWoodenCategoryValuePhp($pdo, $catVal, $userId)) {
                $catLbl = isset($fieldIdxByKey['woodwork_category'])
                    ? (string)$orderFormFields[$fieldIdxByKey['woodwork_category']]['label']
                    : 'Woodwork Type';
                $added[] = ['field_key' => 'woodwork_category', 'label' => $catLbl, 'value' => $catVal];
            }
        }

        foreach ($builtinJobSelects as $fKey => $mKey) {
            if (!$isFieldSelectActive($fKey)) continue;
            $val = trim((string)($nj[$fKey] ?? ''));
            if (isValidMasterSelectOptionValuePhp($val)) {
                $addForMasterKey($fKey, $mKey, $val);
            }
        }

        if (!empty($nj['custom_fields']) && is_array($nj['custom_fields'])) {
            $processCustomEntries($nj['custom_fields']);
        }
    }

    // Order-level built-in select fields
    $priorityVal = trim((string)($body['priority'] ?? ''));
    if ($isFieldSelectActive('priority') && isValidMasterSelectOptionValuePhp($priorityVal)) {
        $addForMasterKey('priority', 'priorities', $priorityVal);
    }

    $prodPlaceVal = trim((string)($body['production_place'] ?? ''));
    if (
        isset($fieldIdxByKey['production_place']) &&
        !empty($orderFormFields[$fieldIdxByKey['production_place']]['is_active']) &&
        strtolower((string)($orderFormFields[$fieldIdxByKey['production_place']]['field_type'] ?? '')) === 'select' &&
        isValidMasterSelectOptionValuePhp($prodPlaceVal)
    ) {
        $addForMasterKey('production_place', 'production_places', $prodPlaceVal);
    }

    // Order-level custom select fields
    if (!empty($orderCustomFields)) {
        $processCustomEntries($orderCustomFields);
    }

    if ($masterChanged) {
        $pdo->prepare(
            'UPDATE master_settings SET order_form_fields_json = ?, select_masters_json = ?, updated_by = ? WHERE id = 1'
        )->execute([
            json_encode($orderFormFields, JSON_UNESCAPED_UNICODE),
            json_encode($selectMasters, JSON_UNESCAPED_UNICODE),
            $userId ?: null,
        ]);
    }

    return $added;
}

function handleBranchesRoutes(string $method, array $segments): void {
    $pdo = getDb();
    ensureMasterSettingsAndBranchesPhp($pdo);
    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

    if ($method === 'GET' && $id === null) {
        $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
        $includeInactive = ($_GET['include_inactive'] ?? '') === 'true'
            && in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true);
        jsonResponse([
            'success' => true,
            'branches' => getBranchesListPhp($pdo, $includeInactive),
        ]);
    }

    $authUser = requireRoles(['admin', 'owner']);

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        $name = trim((string)($body['name'] ?? ''));
        $branchCode = strtoupper(trim((string)($body['branch_code'] ?? '')));
        $branchCode = substr((string)preg_replace('/[^A-Z0-9_-]/', '', $branchCode), 0, 40);
        $prefix = normalizeBranchOrderPrefixPhp((string)($body['order_prefix'] ?? ''));
        $city = substr(trim((string)($body['city'] ?? '')), 0, 100);
        $address = substr(trim((string)($body['address'] ?? '')), 0, 255);
        $phone = substr(trim((string)($body['phone'] ?? '')), 0, 30);
        $managerName = substr(trim((string)($body['manager_name'] ?? '')), 0, 120);
        $email = substr(trim((string)($body['email'] ?? '')), 0, 120);
        $isActive = array_key_exists('is_active', $body) ? (!empty($body['is_active']) ? 1 : 0) : 1;

        if ($name === '' || $prefix === '') {
            jsonResponse(['success' => false, 'message' => 'Branch name and Order ID Prefix are required'], 400);
        }

        $dup = $pdo->prepare('SELECT id FROM branches WHERE LOWER(TRIM(name)) = LOWER(?) LIMIT 1');
        $dup->execute([$name]);
        if ($dup->fetch()) {
            jsonResponse(['success' => false, 'message' => 'A branch with this name already exists'], 409);
        }

        $dupPfx = $pdo->prepare('SELECT id, name FROM branches WHERE UPPER(TRIM(order_prefix)) = ? LIMIT 1');
        $dupPfx->execute([$prefix]);
        if ($existingPfx = $dupPfx->fetch()) {
            jsonResponse([
                'success' => false,
                'message' => "Prefix \"$prefix\" is already used by branch \"{$existingPfx['name']}\"",
            ], 409);
        }

        $sortOrder = isset($body['sort_order']) && $body['sort_order'] !== ''
            ? (int)$body['sort_order']
            : ((int)$pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM branches')->fetchColumn() + 1);

        $ins = $pdo->prepare(
            'INSERT INTO branches (name, branch_code, order_prefix, city, address, phone, manager_name, email, is_active, sort_order, created_by)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([$name, $branchCode, $prefix, $city, $address, $phone, $managerName, $email, $isActive, $sortOrder, $authUser['id'] ?? null]);
        $newId = (int)$pdo->lastInsertId();

        $get = $pdo->prepare('SELECT b.*, 0 AS order_count FROM branches b WHERE b.id = ?');
        $get->execute([$newId]);
        $created = $get->fetch();
        if ($created) {
            $created['id'] = (int)$created['id'];
            $created['is_active'] = (int)$created['is_active'];
            $created['sort_order'] = (int)$created['sort_order'];
            $created['order_count'] = (int)$created['order_count'];
        }
        jsonResponse(['success' => true, 'branch' => $created], 201);
    }

    if (
        ($method === 'DELETE' && $id !== null) ||
        ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'delete')
    ) {
        $totalBranches = (int)$pdo->query('SELECT COUNT(*) FROM branches')->fetchColumn();
        if ($totalBranches <= 1) {
            jsonResponse(['success' => false, 'message' => 'At least one branch must remain configured'], 400);
        }
        $curStmt = $pdo->prepare('SELECT id FROM branches WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        if (!$curStmt->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Branch not found'], 404);
        }
        $ordCntStmt = $pdo->prepare('SELECT COUNT(*) FROM orders WHERE branch_id = ?');
        $ordCntStmt->execute([$id]);
        $used = (int)$ordCntStmt->fetchColumn();
        if ($used > 0) {
            jsonResponse([
                'success' => false,
                'message' => "Cannot delete this branch because $used order(s) reference it. Disable it instead.",
            ], 400);
        }
        $pdo->prepare('DELETE FROM branches WHERE id = ?')->execute([$id]);
        jsonResponse(['success' => true, 'message' => 'Branch deleted']);
    }

    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $id !== null && (($segments[1] ?? '') === '' || ($segments[1] ?? '') === 'update')) {
        $body = getJsonBody();
        $curStmt = $pdo->prepare('SELECT * FROM branches WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        $current = $curStmt->fetch();
        if (!$current) {
            jsonResponse(['success' => false, 'message' => 'Branch not found'], 404);
        }

        $fields = [];
        $params = [];
        $newName = null;

        if (array_key_exists('name', $body)) {
            $trimmed = trim((string)$body['name']);
            if ($trimmed === '') {
                jsonResponse(['success' => false, 'message' => 'Branch name cannot be empty'], 400);
            }
            $dup = $pdo->prepare('SELECT id FROM branches WHERE LOWER(TRIM(name)) = LOWER(?) AND id <> ? LIMIT 1');
            $dup->execute([$trimmed, $id]);
            if ($dup->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Another branch already uses this name'], 409);
            }
            $fields[] = 'name = ?';
            $params[] = $trimmed;
            $newName = $trimmed;
        }
        if (array_key_exists('order_prefix', $body)) {
            $prefix = normalizeBranchOrderPrefixPhp((string)$body['order_prefix']);
            if ($prefix === '') {
                jsonResponse(['success' => false, 'message' => 'Order ID Prefix must contain letters or numbers'], 400);
            }
            $dupPfx = $pdo->prepare('SELECT id, name FROM branches WHERE UPPER(TRIM(order_prefix)) = ? AND id <> ? LIMIT 1');
            $dupPfx->execute([$prefix, $id]);
            if ($existingPfx = $dupPfx->fetch()) {
                jsonResponse([
                    'success' => false,
                    'message' => "Prefix \"$prefix\" is already used by branch \"{$existingPfx['name']}\"",
                ], 409);
            }
            $fields[] = 'order_prefix = ?';
            $params[] = $prefix;
        }
        if (array_key_exists('branch_code', $body)) {
            $bCode = strtoupper(trim((string)$body['branch_code']));
            $bCode = substr((string)preg_replace('/[^A-Z0-9_-]/', '', $bCode), 0, 40);
            $fields[] = 'branch_code = ?';
            $params[] = $bCode;
        }
        if (array_key_exists('city', $body)) {
            $fields[] = 'city = ?';
            $params[] = substr(trim((string)$body['city']), 0, 100);
        }
        if (array_key_exists('address', $body)) {
            $fields[] = 'address = ?';
            $params[] = substr(trim((string)$body['address']), 0, 255);
        }
        if (array_key_exists('phone', $body)) {
            $fields[] = 'phone = ?';
            $params[] = substr(trim((string)$body['phone']), 0, 30);
        }
        if (array_key_exists('manager_name', $body)) {
            $fields[] = 'manager_name = ?';
            $params[] = substr(trim((string)$body['manager_name']), 0, 120);
        }
        if (array_key_exists('email', $body)) {
            $fields[] = 'email = ?';
            $params[] = substr(trim((string)$body['email']), 0, 120);
        }
        if (array_key_exists('sort_order', $body)) {
            $fields[] = 'sort_order = ?';
            $params[] = (int)$body['sort_order'];
        }
        if (array_key_exists('is_active', $body)) {
            $fields[] = 'is_active = ?';
            $params[] = !empty($body['is_active']) ? 1 : 0;
        }

        if (!$fields) {
            jsonResponse(['success' => false, 'message' => 'No fields to update'], 400);
        }

        $params[] = $id;
        $pdo->prepare('UPDATE branches SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);

        if ($newName !== null && strcasecmp((string)$current['name'], $newName) !== 0) {
            $pdo->prepare('UPDATE orders SET branch_name = ? WHERE branch_id = ?')->execute([$newName, $id]);
        }

        $get = $pdo->prepare('SELECT b.*, (SELECT COUNT(*) FROM orders o WHERE o.branch_id = b.id) AS order_count FROM branches b WHERE b.id = ?');
        $get->execute([$id]);
        $updated = $get->fetch();
        if ($updated) {
            $updated['id'] = (int)$updated['id'];
            $updated['is_active'] = (int)$updated['is_active'];
            $updated['sort_order'] = (int)$updated['sort_order'];
            $updated['order_count'] = (int)$updated['order_count'];
        }
        jsonResponse(['success' => true, 'branch' => $updated]);
    }

    jsonResponse(['success' => false, 'message' => 'Branches endpoint not found'], 404);
}

function handleMasterSettingsRoutes(string $method, array $segments): void {
    $pdo = getDb();
    ensureMasterSettingsAndBranchesPhp($pdo);

    if ($method === 'GET' && (($segments[0] ?? '') === '' || ($segments[0] ?? '') === 'settings')) {
        $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
        $role = (string)($authUser['role'] ?? '');
        $isAdminOrOwner = in_array($role, ['admin', 'owner'], true);
        $includeInactive = $isAdminOrOwner && (($_GET['include_inactive'] ?? '') === 'true');
        jsonResponse([
            'success' => true,
            'settings' => getMasterSettingsPhp($pdo, $includeInactive, $isAdminOrOwner),
        ]);
    }

    // POST /api/master-settings/add-option — Allow Sales / Owner / Admin to add a new "Other" select value under its Master Settings label
    if ($method === 'POST' && ($segments[0] ?? '') === 'add-option') {
        $authUser = requireRoles(['admin', 'owner', 'sales']);
        $body = getJsonBody();
        $fieldKey = trim((string)($body['field_key'] ?? ''));
        $value = trim((string)($body['value'] ?? ''));
        $branchPrefix = trim((string)($body['branch_order_prefix'] ?? ''));
        if ($fieldKey === '' || !isValidMasterSelectOptionValuePhp($value)) {
            jsonResponse(['success' => false, 'message' => 'Valid field_key and option value are required'], 400);
        }
        $result = addSingleMasterSelectOptionPhp($pdo, $fieldKey, $value, (int)($authUser['id'] ?? 0), $branchPrefix);
        $role = (string)($authUser['role'] ?? '');
        $isAdminOrOwner = in_array($role, ['admin', 'owner'], true);
        jsonResponse([
            'success' => true,
            'added' => (bool)$result['added'],
            'value' => $result['value'],
            'branch' => $result['branch'] ?? null,
            'settings' => getMasterSettingsPhp($pdo, $isAdminOrOwner, $isAdminOrOwner),
        ]);
    }

    $authUser = requireRoles(['admin', 'owner']);

    if ($method === 'POST' && ($segments[0] ?? '') === 'verify-price-code') {
        $body = getJsonBody();
        $entered = trim((string)($body['code'] ?? ''));
        if ($entered === '') {
            jsonResponse(['success' => false, 'message' => 'Please enter the Price Unlock Code'], 400);
        }
        $cur = $pdo->query('SELECT price_unlock_code FROM master_settings WHERE id = 1 LIMIT 1')->fetch();
        $expected = trim((string)($cur['price_unlock_code'] ?? 'ST2026'));
        $isDefault = ($expected === '' || $expected === '1234' || $expected === 'ST2026');
        $matched = $isDefault
            ? (hash_equals('ST2026', $entered) || hash_equals('1234', $entered))
            : hash_equals($expected, $entered);
        if (!$matched) {
            jsonResponse(['success' => false, 'message' => 'Invalid Price Unlock Code'], 403);
        }
        jsonResponse(['success' => true, 'unlocked' => true]);
    }

    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && (($segments[0] ?? '') === '' || ($segments[0] ?? '') === 'settings')) {
        $body = getJsonBody();
        $cur = $pdo->query('SELECT * FROM master_settings WHERE id = 1 LIMIT 1')->fetch();

        $selectMasters = array_key_exists('select_masters', $body)
            ? sanitizeSelectMastersPhp($body['select_masters'])
            : sanitizeSelectMastersPhp(parseJsonField($cur['select_masters_json'] ?? null, getDefaultSelectMastersPhp()));

        $orderFormFields = array_key_exists('order_form_fields', $body)
            ? sanitizeOrderFormFieldsPhp($body['order_form_fields'], $selectMasters)
            : sanitizeOrderFormFieldsPhp(parseJsonField($cur['order_form_fields_json'] ?? null, getDefaultOrderFormFieldsPhp()), $selectMasters);

        $extraSql = '';
        $params = [
            json_encode($orderFormFields, JSON_UNESCAPED_UNICODE),
            json_encode($selectMasters, JSON_UNESCAPED_UNICODE),
        ];

        if (array_key_exists('gemini_api_key', $body)) {
            $newKey = trim((string)$body['gemini_api_key']);
            $extraSql .= ', gemini_api_key = ?';
            $params[] = $newKey !== '' ? $newKey : null;
        }
        if (array_key_exists('price_unlock_code', $body)) {
            $newCode = trim((string)$body['price_unlock_code']);
            if ($newCode === '' || strlen($newCode) < 3) {
                jsonResponse(['success' => false, 'message' => 'Price Unlock Code must be at least 3 characters'], 400);
            }
            $extraSql .= ', price_unlock_code = ?';
            $params[] = substr($newCode, 0, 80);
        }
        if (array_key_exists('fcm_enabled', $body)) {
            $extraSql .= ', fcm_enabled = ?';
            $params[] = !empty($body['fcm_enabled']) ? 1 : 0;
        }
        if (!empty($body['clear_firebase_config'])) {
            $extraSql .= ', firebase_service_account_json = NULL, firebase_project_id = NULL';
        } elseif (array_key_exists('firebase_service_account_json', $body)) {
            $rawSa = trim((string)$body['firebase_service_account_json']);
            if ($rawSa !== '') {
                $parsedSa = parseFirebaseServiceAccountPhp($rawSa);
                if ($parsedSa === null) {
                    jsonResponse([
                        'success' => false,
                        'message' => 'Invalid Firebase Service Account JSON. Must include project_id, client_email, and private_key from Firebase Console → Service Accounts.',
                    ], 400);
                }
                $extraSql .= ', firebase_service_account_json = ?, firebase_project_id = ?';
                $params[] = $rawSa;
                $params[] = substr($parsedSa['project_id'], 0, 120);
            }
        }
        $params[] = (int)$authUser['id'];

        $pdo->prepare(
            "UPDATE master_settings SET order_form_fields_json = ?, select_masters_json = ?$extraSql, updated_by = ? WHERE id = 1"
        )->execute($params);

        jsonResponse([
            'success' => true,
            'message' => 'Master settings saved successfully',
            'settings' => getMasterSettingsPhp($pdo, true, true),
        ]);
    }

    if ($method === 'POST' && ($segments[0] ?? '') === 'reset') {
        $pdo->prepare(
            'UPDATE master_settings SET order_form_fields_json = ?, select_masters_json = ?, updated_by = ? WHERE id = 1'
        )->execute([
            json_encode(getDefaultOrderFormFieldsPhp(), JSON_UNESCAPED_UNICODE),
            json_encode(getDefaultSelectMastersPhp(), JSON_UNESCAPED_UNICODE),
            (int)$authUser['id'],
        ]);
        jsonResponse([
            'success' => true,
            'message' => 'Master settings reset to defaults',
            'settings' => getMasterSettingsPhp($pdo, true, true),
        ]);
    }

    jsonResponse(['success' => false, 'message' => 'Master settings endpoint not found'], 404);
}

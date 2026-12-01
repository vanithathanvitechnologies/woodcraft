<?php

function getDefaultWoodRatesPhp(): array {
    return [
        [
            'id' => 'nilambur_teak',
            'name' => 'நிலம்பூர் தேக்கு (Nilambur Teak)',
            'regular_rate' => 7000,
            'plank_std_rate' => 9000,
            'plank_heavy_rate' => 10000,
            'plank_jumbo_rate' => 12000,
        ],
        [
            'id' => 'mini_burma_teak',
            'name' => 'மினி பர்மா தேக்கு (Mini Burma Teak)',
            'regular_rate' => 5000,
            'plank_std_rate' => 7500,
            'plank_heavy_rate' => 8500,
            'plank_jumbo_rate' => 9500,
        ],
        [
            'id' => 'burma_teak',
            'name' => 'Burma Teak (A-Grade)',
            'regular_rate' => 9500,
            'plank_std_rate' => 13000,
            'plank_heavy_rate' => 14000,
            'plank_jumbo_rate' => 15000,
        ],
        [
            'id' => 'ghana_teak',
            'name' => 'Ghana Teak',
            'regular_rate' => 5500,
            'plank_std_rate' => 8000,
            'plank_heavy_rate' => 9000,
            'plank_jumbo_rate' => 10500,
        ],
    ];
}

function getDefaultChargeItemsPhp(): array {
    return [
        ['id' => 'carving_lakshmi', 'group' => 'Carving', 'name' => 'Hand Carving — Centre Lakshmi', 'unit' => 'Fixed', 'price' => 35000],
        ['id' => 'carving_arch', 'group' => 'Carving', 'name' => 'Hand Carving — Full Arch / Deity', 'unit' => 'Fixed', 'price' => 150000],
        ['id' => 'carving_karaikudi', 'group' => 'Carving', 'name' => 'Hand Carving — Heavy Carved Arch', 'unit' => 'Fixed', 'price' => 170000],
        ['id' => 'carving_mandapa', 'group' => 'Carving', 'name' => 'Hand Carving — Mandapa Full Frame', 'unit' => 'Fixed', 'price' => 375000],
        ['id' => 'carving_cnc', 'group' => 'Carving', 'name' => 'CNC Design Door', 'unit' => 'Fixed', 'price' => 6000],
        ['id' => 'polish_primer_sealer_lab', 'group' => 'Polish', 'name' => 'Primer + Sealer + Polish + Labour', 'unit' => 'Fixed', 'price' => 50000],
        ['id' => 'polish_sealer_primer', 'group' => 'Polish', 'name' => 'Sealer + Primer + Polish', 'unit' => 'Fixed', 'price' => 60000],
        ['id' => 'polish_matt', 'group' => 'Polish', 'name' => 'Matt Polish / Sealer (Door + நிலை)', 'unit' => 'Fixed', 'price' => 150000],
        ['id' => 'pillar_std', 'group' => 'Pillars', 'name' => 'Pillar Design (Standard)', 'unit' => 'Per Nos', 'price' => 50000],
        ['id' => 'pillar_heavy', 'group' => 'Pillars', 'name' => "Pillar Design (7' Heavy)", 'unit' => 'Per Nos', 'price' => 65000],
        ['id' => 'gajamugam', 'group' => 'Pillars', 'name' => 'கஜமுகம் (Gajamugam)', 'unit' => 'Per Nos', 'price' => 20000],
        ['id' => 'yali_35', 'group' => 'Pillars', 'name' => "Yali Design (3½')", 'unit' => 'Per Nos', 'price' => 50000],
        ['id' => 'labour_door', 'group' => 'Labour', 'name' => 'Door / Arch Labour', 'unit' => 'Fixed', 'price' => 50400],
        ['id' => 'labour_mandapa', 'group' => 'Labour', 'name' => 'Mandapa Main Entrance Labour', 'unit' => 'Fixed', 'price' => 60000],
        ['id' => 'labour_heavy', 'group' => 'Labour', 'name' => 'Heavy Carved Door Labour', 'unit' => 'Fixed', 'price' => 67200],
        ['id' => 'labour_elevation', 'group' => 'Labour', 'name' => "Full 14' Elevation Labour", 'unit' => 'Fixed', 'price' => 280000],
        ['id' => 'paste_small', 'group' => 'Labour', 'name' => 'Paste + கிளாம்பு (Standard Door)', 'unit' => 'Fixed', 'price' => 3500],
        ['id' => 'paste_mandapa', 'group' => 'Labour', 'name' => 'Paste + கிளாம்பு (Mandapa)', 'unit' => 'Fixed', 'price' => 6500],
        ['id' => 'paste_elevation', 'group' => 'Labour', 'name' => 'Paste + கிளாம்பு (Full Elevation)', 'unit' => 'Fixed', 'price' => 7500],
    ];
}

function getDefaultExtraChargesNotePhp(): string {
    return 'Extra: Delivery, Door Hardwares, Locks, Handles, Glass & Site Fitting charges separate.';
}

function getDefaultQuotationTermsPhp(): string {
    return implode("\n", [
        '1. டெலிவரி கட்டணம் தனி (Delivery charges extra).',
        '2. டோர் ஹார்ட்வேர்ஸ், லாக் கைப்பிடி, க்ளாஸ் etc தனி.',
        '3. டோர் பிட்டிங் & சைட் ஒர்க் கட்டணம் தனி.',
        '4. ஸ்பெஷல் கிரில் மாடல் ஆக இருந்தால் தனி ரேட் வரும்.',
        '5. உங்களுக்கான பிரத்யேகமான அளவில் பொருட்களை டிசைன் செய்ய வேண்டி இருப்பதால் ரிட்டர்ன் கிடையாது.',
        '6. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த தேதியில் இருந்து ஒரு வாரத்தில் டெலிவரி செய்யப்படும்.',
        '7. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த பிறகு திரும்ப டிசைன் & மாடல் மாற்ற ஏற்றுக்கொள்ளப்பட மாட்டாது.',
        '8. பிட்டிங் கார்பென்டர் தேவைப்பட்டால் 6 நாட்களுக்கு முன் அவர்களை புக் செய்யவேண்டும்.',
        '9. அளவு எடுக்கும் இடத்தில் ஆர்டர் கொடுப்பவர் உடன் இருக்க வேண்டும்.',
    ]);
}

function ensurePricingTablesPhp(PDO $pdo): void {
    static $initialized = false;
    if ($initialized) {
        return;
    }

    $pdo->exec("
        CREATE TABLE IF NOT EXISTS pricing_settings (
            id INT PRIMARY KEY,
            wood_rates_json LONGTEXT NOT NULL,
            charge_items_json LONGTEXT NOT NULL,
            plank_width_threshold DECIMAL(6, 2) NOT NULL DEFAULT 6.00,
            planing_rate_per_cft DECIMAL(10, 2) NOT NULL DEFAULT 300.00,
            seasoning_rate_per_cft DECIMAL(10, 2) NOT NULL DEFAULT 350.00,
            gst_percent DECIMAL(5, 2) NOT NULL DEFAULT 18.00,
            gst_wood_only TINYINT(1) NOT NULL DEFAULT 1,
            round_up_cft TINYINT(1) NOT NULL DEFAULT 0,
            enable_wood_compare TINYINT(1) NOT NULL DEFAULT 1,
            ms_grill_rate_per_kg DECIMAL(10, 2) NOT NULL DEFAULT 130.00,
            extra_charges_note VARCHAR(500) NOT NULL DEFAULT '',
            terms_text TEXT NULL,
            updated_by INT NULL,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ");

    try {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS order_pricing_estimates (
                id INT AUTO_INCREMENT PRIMARY KEY,
                order_id INT NOT NULL UNIQUE,
                wood_species VARCHAR(150) NOT NULL DEFAULT 'Nilambur Teak',
                plank_tier VARCHAR(30) NOT NULL DEFAULT 'plank_heavy_rate',
                compare_enabled TINYINT(1) NOT NULL DEFAULT 0,
                compare_wood_species VARCHAR(150) NULL,
                size_rows_json LONGTEXT NOT NULL,
                addons_json LONGTEXT NOT NULL,
                summary_json LONGTEXT NOT NULL,
                estimated_total DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                final_agreed_price DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                advance_amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                balance_amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                notes TEXT NULL,
                updated_by INT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_order_pricing_order (order_id),
                CONSTRAINT fk_order_pricing_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ");
    } catch (Throwable $e) {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS order_pricing_estimates (
                id INT AUTO_INCREMENT PRIMARY KEY,
                order_id INT NOT NULL UNIQUE,
                wood_species VARCHAR(150) NOT NULL DEFAULT 'Nilambur Teak',
                plank_tier VARCHAR(30) NOT NULL DEFAULT 'plank_heavy_rate',
                compare_enabled TINYINT(1) NOT NULL DEFAULT 0,
                compare_wood_species VARCHAR(150) NULL,
                size_rows_json LONGTEXT NOT NULL,
                addons_json LONGTEXT NOT NULL,
                summary_json LONGTEXT NOT NULL,
                estimated_total DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                final_agreed_price DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                advance_amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                balance_amount DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
                notes TEXT NULL,
                updated_by INT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_order_pricing_order (order_id)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ");
    }

    $exists = (int)$pdo->query('SELECT COUNT(*) FROM pricing_settings WHERE id = 1')->fetchColumn();
    if ($exists === 0) {
        $ins = $pdo->prepare(
            'INSERT INTO pricing_settings (
                id, wood_rates_json, charge_items_json,
                plank_width_threshold, planing_rate_per_cft, seasoning_rate_per_cft,
                gst_percent, gst_wood_only, round_up_cft, enable_wood_compare,
                ms_grill_rate_per_kg, extra_charges_note, terms_text
            ) VALUES (1, ?, ?, 6.00, 300.00, 350.00, 18.00, 1, 0, 1, 130.00, ?, ?)'
        );
        $ins->execute([
            json_encode(getDefaultWoodRatesPhp(), JSON_UNESCAPED_UNICODE),
            json_encode(getDefaultChargeItemsPhp(), JSON_UNESCAPED_UNICODE),
            getDefaultExtraChargesNotePhp(),
            getDefaultQuotationTermsPhp(),
        ]);
    }

    $initialized = true;
}

function getPricingSettingsPhp(PDO $pdo): array {
    ensurePricingTablesPhp($pdo);
    $row = $pdo->query('SELECT * FROM pricing_settings WHERE id = 1 LIMIT 1')->fetch();
    if (!$row) {
        return [
            'wood_rates' => getDefaultWoodRatesPhp(),
            'charge_items' => getDefaultChargeItemsPhp(),
            'plank_width_threshold' => 6.0,
            'planing_rate_per_cft' => 300.0,
            'seasoning_rate_per_cft' => 350.0,
            'gst_percent' => 18.0,
            'gst_wood_only' => true,
            'round_up_cft' => false,
            'enable_wood_compare' => true,
            'ms_grill_rate_per_kg' => 130.0,
            'extra_charges_note' => getDefaultExtraChargesNotePhp(),
            'terms_text' => getDefaultQuotationTermsPhp(),
            'updated_at' => null,
        ];
    }

    return [
        'wood_rates' => parseJsonField($row['wood_rates_json'] ?? null, getDefaultWoodRatesPhp()),
        'charge_items' => parseJsonField($row['charge_items_json'] ?? null, getDefaultChargeItemsPhp()),
        'plank_width_threshold' => (float)$row['plank_width_threshold'],
        'planing_rate_per_cft' => (float)$row['planing_rate_per_cft'],
        'seasoning_rate_per_cft' => (float)$row['seasoning_rate_per_cft'],
        'gst_percent' => (float)$row['gst_percent'],
        'gst_wood_only' => (bool)((int)$row['gst_wood_only']),
        'round_up_cft' => (bool)((int)$row['round_up_cft']),
        'enable_wood_compare' => (bool)((int)$row['enable_wood_compare']),
        'ms_grill_rate_per_kg' => (float)$row['ms_grill_rate_per_kg'],
        'extra_charges_note' => (string)($row['extra_charges_note'] ?? getDefaultExtraChargesNotePhp()),
        'terms_text' => (string)($row['terms_text'] ?? getDefaultQuotationTermsPhp()),
        'updated_at' => $row['updated_at'] ?? null,
    ];
}

function sanitizeWoodRatesPhp($raw): array {
    if (!is_array($raw)) {
        return getDefaultWoodRatesPhp();
    }
    $clean = [];
    foreach ($raw as $idx => $item) {
        if (!is_array($item)) continue;
        $name = trim((string)($item['name'] ?? ''));
        if ($name === '') continue;
        $id = trim((string)($item['id'] ?? ''));
        if ($id === '') {
            $id = 'wood_' . ($idx + 1) . '_' . substr(md5($name . $idx), 0, 6);
        }
        $clean[] = [
            'id' => $id,
            'name' => $name,
            'regular_rate' => max(0, (float)($item['regular_rate'] ?? 0)),
            'plank_std_rate' => max(0, (float)($item['plank_std_rate'] ?? 0)),
            'plank_heavy_rate' => max(0, (float)($item['plank_heavy_rate'] ?? 0)),
            'plank_jumbo_rate' => max(0, (float)($item['plank_jumbo_rate'] ?? 0)),
        ];
    }
    return count($clean) > 0 ? $clean : getDefaultWoodRatesPhp();
}

function sanitizeChargeItemsPhp($raw): array {
    if (!is_array($raw)) {
        return getDefaultChargeItemsPhp();
    }
    $allowedGroups = ['Carving', 'Polish', 'Pillars', 'Labour'];
    $allowedUnits = ['Fixed', 'Per Nos', 'Per CFT', 'Per kg'];
    $clean = [];
    foreach ($raw as $idx => $item) {
        if (!is_array($item)) continue;
        $name = trim((string)($item['name'] ?? ''));
        if ($name === '') continue;
        $group = trim((string)($item['group'] ?? 'Carving'));
        if (!in_array($group, $allowedGroups, true)) {
            $group = 'Labour';
        }
        $unit = trim((string)($item['unit'] ?? 'Fixed'));
        if (!in_array($unit, $allowedUnits, true)) {
            $unit = 'Fixed';
        }
        $id = trim((string)($item['id'] ?? ''));
        if ($id === '') {
            $id = 'chg_' . ($idx + 1) . '_' . substr(md5($name . $idx), 0, 6);
        }
        $clean[] = [
            'id' => $id,
            'group' => $group,
            'name' => $name,
            'unit' => $unit,
            'price' => max(0, (float)($item['price'] ?? 0)),
        ];
    }
    return $clean;
}

function getOrderPricingEstimatePhp(PDO $pdo, int $orderId): ?array {
    ensurePricingTablesPhp($pdo);
    $stmt = $pdo->prepare('SELECT * FROM order_pricing_estimates WHERE order_id = ? LIMIT 1');
    $stmt->execute([$orderId]);
    $row = $stmt->fetch();
    if (!$row) {
        return null;
    }

    return [
        'id' => (int)$row['id'],
        'order_id' => (int)$row['order_id'],
        'wood_species' => (string)$row['wood_species'],
        'plank_tier' => (string)$row['plank_tier'],
        'compare_enabled' => (bool)((int)$row['compare_enabled']),
        'compare_wood_species' => $row['compare_wood_species'] !== null ? (string)$row['compare_wood_species'] : '',
        'size_rows' => parseJsonField($row['size_rows_json'] ?? null, []),
        'addons' => parseJsonField($row['addons_json'] ?? null, []),
        'summary' => parseJsonField($row['summary_json'] ?? null, []),
        'estimated_total' => (float)$row['estimated_total'],
        'final_agreed_price' => (float)$row['final_agreed_price'],
        'advance_amount' => (float)$row['advance_amount'],
        'balance_amount' => (float)$row['balance_amount'],
        'notes' => (string)($row['notes'] ?? ''),
        'updated_at' => $row['updated_at'] ?? null,
    ];
}

function saveOrderPricingEstimatePhp(PDO $pdo, int $orderId, array $body, int $userId): array {
    ensurePricingTablesPhp($pdo);

    $chk = $pdo->prepare('SELECT id, wood_species FROM orders WHERE id = ? LIMIT 1');
    $chk->execute([$orderId]);
    $ord = $chk->fetch();
    if (!$ord) {
        jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
    }

    $woodSpecies = trim((string)($body['wood_species'] ?? $ord['wood_species'] ?? 'Nilambur Teak'));
    $plankTier = trim((string)($body['plank_tier'] ?? 'plank_heavy_rate'));
    if (!in_array($plankTier, ['plank_std_rate', 'plank_heavy_rate', 'plank_jumbo_rate'], true)) {
        $plankTier = 'plank_heavy_rate';
    }
    $compareEnabled = !empty($body['compare_enabled']) ? 1 : 0;
    $compareWood = trim((string)($body['compare_wood_species'] ?? ''));

    $sizeRows = is_array($body['size_rows'] ?? null) ? $body['size_rows'] : [];
    $addons = is_array($body['addons'] ?? null) ? $body['addons'] : [];
    $summary = is_array($body['summary'] ?? null) ? $body['summary'] : [];

    $estimatedTotal = max(0, (float)($body['estimated_total'] ?? 0));
    $finalAgreed = array_key_exists('final_agreed_price', $body) && $body['final_agreed_price'] !== ''
        ? max(0, (float)$body['final_agreed_price'])
        : $estimatedTotal;
    $advance = max(0, (float)($body['advance_amount'] ?? 0));
    $balance = max(0, $finalAgreed - $advance);
    $notes = trim((string)($body['notes'] ?? ''));

    $pdo->beginTransaction();
    try {
        $stmt = $pdo->prepare(
            'INSERT INTO order_pricing_estimates (
                order_id, wood_species, plank_tier, compare_enabled, compare_wood_species,
                size_rows_json, addons_json, summary_json,
                estimated_total, final_agreed_price, advance_amount, balance_amount,
                notes, updated_by
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                wood_species = VALUES(wood_species),
                plank_tier = VALUES(plank_tier),
                compare_enabled = VALUES(compare_enabled),
                compare_wood_species = VALUES(compare_wood_species),
                size_rows_json = VALUES(size_rows_json),
                addons_json = VALUES(addons_json),
                summary_json = VALUES(summary_json),
                estimated_total = VALUES(estimated_total),
                final_agreed_price = VALUES(final_agreed_price),
                advance_amount = VALUES(advance_amount),
                balance_amount = VALUES(balance_amount),
                notes = VALUES(notes),
                updated_by = VALUES(updated_by)'
        );
        $stmt->execute([
            $orderId,
            $woodSpecies,
            $plankTier,
            $compareEnabled,
            $compareWood !== '' ? $compareWood : null,
            json_encode($sizeRows, JSON_UNESCAPED_UNICODE),
            json_encode($addons, JSON_UNESCAPED_UNICODE),
            json_encode($summary, JSON_UNESCAPED_UNICODE),
            $estimatedTotal,
            $finalAgreed,
            $advance,
            $balance,
            $notes !== '' ? $notes : null,
            $userId,
        ]);

        // Keep parent orders totals synced for reports & order list
        $pdo->prepare('UPDATE orders SET total_cost = ?, advance_amount = ?, balance_amount = ? WHERE id = ?')
            ->execute([$finalAgreed, $advance, $balance, $orderId]);

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }

    return getOrderPricingEstimatePhp($pdo, $orderId) ?? [];
}

function handlePricingRoutes(string $method, array $segments): void {
    $authUser = requireRoles(['admin', 'owner']);
    $pdo = getDb();
    ensurePricingTablesPhp($pdo);

    $sub = $segments[0] ?? 'settings';

    // GET /api/pricing/settings (or /api/pricing)
    if ($method === 'GET' && ($sub === '' || $sub === 'settings')) {
        jsonResponse([
            'success' => true,
            'settings' => getPricingSettingsPhp($pdo),
        ]);
    }

    // PUT or POST /api/pricing/settings
    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $sub === 'settings' && !isset($segments[1])) {
        $body = getJsonBody();
        $woodRates = sanitizeWoodRatesPhp($body['wood_rates'] ?? null);
        $chargeItems = sanitizeChargeItemsPhp($body['charge_items'] ?? null);
        $threshold = max(1, (float)($body['plank_width_threshold'] ?? 6));
        $planing = max(0, (float)($body['planing_rate_per_cft'] ?? 300));
        $seasoning = max(0, (float)($body['seasoning_rate_per_cft'] ?? 350));
        $gst = max(0, min(100, (float)($body['gst_percent'] ?? 18)));
        $gstWoodOnly = array_key_exists('gst_wood_only', $body) ? (!empty($body['gst_wood_only']) ? 1 : 0) : 1;
        $roundUpCft = !empty($body['round_up_cft']) ? 1 : 0;
        $enableCompare = array_key_exists('enable_wood_compare', $body) ? (!empty($body['enable_wood_compare']) ? 1 : 0) : 1;
        $msGrillRate = max(0, (float)($body['ms_grill_rate_per_kg'] ?? 130));
        $extraNote = trim((string)($body['extra_charges_note'] ?? getDefaultExtraChargesNotePhp()));
        $termsText = trim((string)($body['terms_text'] ?? getDefaultQuotationTermsPhp()));

        $upd = $pdo->prepare(
            'UPDATE pricing_settings SET
                wood_rates_json = ?,
                charge_items_json = ?,
                plank_width_threshold = ?,
                planing_rate_per_cft = ?,
                seasoning_rate_per_cft = ?,
                gst_percent = ?,
                gst_wood_only = ?,
                round_up_cft = ?,
                enable_wood_compare = ?,
                ms_grill_rate_per_kg = ?,
                extra_charges_note = ?,
                terms_text = ?,
                updated_by = ?
             WHERE id = 1'
        );
        $upd->execute([
            json_encode($woodRates, JSON_UNESCAPED_UNICODE),
            json_encode($chargeItems, JSON_UNESCAPED_UNICODE),
            $threshold,
            $planing,
            $seasoning,
            $gst,
            $gstWoodOnly,
            $roundUpCft,
            $enableCompare,
            $msGrillRate,
            $extraNote,
            $termsText,
            (int)$authUser['id'],
        ]);

        jsonResponse([
            'success' => true,
            'message' => 'Pricing settings saved successfully',
            'settings' => getPricingSettingsPhp($pdo),
        ]);
    }

    // POST /api/pricing/settings/reset
    if ($method === 'POST' && $sub === 'settings' && ($segments[1] ?? '') === 'reset') {
        $upd = $pdo->prepare(
            'UPDATE pricing_settings SET
                wood_rates_json = ?,
                charge_items_json = ?,
                plank_width_threshold = 6.00,
                planing_rate_per_cft = 300.00,
                seasoning_rate_per_cft = 350.00,
                gst_percent = 18.00,
                gst_wood_only = 1,
                round_up_cft = 0,
                enable_wood_compare = 1,
                ms_grill_rate_per_kg = 130.00,
                extra_charges_note = ?,
                terms_text = ?,
                updated_by = ?
             WHERE id = 1'
        );
        $upd->execute([
            json_encode(getDefaultWoodRatesPhp(), JSON_UNESCAPED_UNICODE),
            json_encode(getDefaultChargeItemsPhp(), JSON_UNESCAPED_UNICODE),
            getDefaultExtraChargesNotePhp(),
            getDefaultQuotationTermsPhp(),
            (int)$authUser['id'],
        ]);

        jsonResponse([
            'success' => true,
            'message' => 'Pricing settings reset to Suresh Timbers defaults',
            'settings' => getPricingSettingsPhp($pdo),
        ]);
    }

    jsonResponse(['success' => false, 'message' => 'Pricing endpoint not found'], 404);
}

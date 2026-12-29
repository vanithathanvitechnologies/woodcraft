<?php
require_once __DIR__ . '/../helpers/notifications.php';
require_once __DIR__ . '/../helpers/process_steps.php';
require_once __DIR__ . '/../helpers/job_sheet_parser.php';
require_once __DIR__ . '/pricing.php';
require_once __DIR__ . '/master_settings.php';

function sanitizeCustomFieldEntriesPhp($raw, bool $forWorkshop = false): array {
    if (!is_array($raw)) return [];
    $out = [];
    foreach ($raw as $item) {
        if (!is_array($item)) continue;
        $label = trim((string)($item['label'] ?? ''));
        $value = trim((string)($item['value'] ?? ''));
        $fieldKey = trim((string)($item['field_key'] ?? ''));
        $showInWorkshop = !array_key_exists('show_in_workshop', $item) || !empty($item['show_in_workshop']);
        if ($forWorkshop && !$showInWorkshop) {
            continue;
        }
        if ($label === '' && $fieldKey === '') continue;
        if ($value === '') continue;
        $out[] = [
            'field_key' => $fieldKey,
            'label' => $label !== '' ? $label : $fieldKey,
            'value' => $value,
            'show_in_workshop' => $showInWorkshop,
        ];
    }
    return $out;
}

function getOrderJobsListPhp(PDO $pdo, array $order, bool $forWorkshop = false, bool $withDesigns = true): array {
    $orderId = (int)($order['id'] ?? 0);
    if ($orderId <= 0) return [];

    $stmt = $pdo->prepare('SELECT * FROM order_jobs WHERE order_id = ? ORDER BY job_index ASC, id ASC');
    $stmt->execute([$orderId]);
    $rows = $stmt->fetchAll();

    if (empty($rows)) {
        // Backward compatibility for legacy single-job orders created prior to order_jobs table
        $refIds = parseJsonField($order['reference_design_ids'] ?? null, []);
        $refEls = parseJsonField($order['reference_elements'] ?? null, []);
        $customFields = sanitizeCustomFieldEntriesPhp(
            parseJsonField($order['custom_fields_json'] ?? null, []),
            $forWorkshop
        );
        $single = [
            'id' => null,
            'order_id' => $orderId,
            'job_index' => 1,
            'job_code' => (string)($order['job_id'] ?? ('Order #' . $orderId)),
            'woodwork_category' => (string)($order['woodwork_category'] ?? 'Door'),
            'width_inches' => $order['width_inches'] ?? 36,
            'height_inches' => $order['height_inches'] ?? 84,
            'frame_section' => (string)($order['frame_section'] ?? '5 x 3 inch'),
            'door_thickness' => (string)($order['door_thickness'] ?? '1.75 inch (45mm)'),
            'leaf_type' => (string)($order['leaf_type'] ?? 'Single Leaf'),
            'wood_species' => (string)($order['wood_species'] ?? 'Burma Teak'),
            'carving_pattern' => (string)($order['carving_pattern'] ?? ''),
            'polish_shade' => (string)($order['polish_shade'] ?? 'Natural Teak Matte'),
            'hardware' => (string)($order['hardware'] ?? ''),
            'quantity' => (int)($order['quantity'] ?? 1),
            'job_status' => 'pending',
            'custom_notes' => $forWorkshop ? '' : (string)($order['custom_notes'] ?? ''),
            'workshop_notes' => (string)($order['workshop_notes'] ?? ''),
            'custom_fields' => $customFields,
            'reference_design_ids' => $refIds,
            'reference_elements' => $refEls,
            'ai_output_image_url' => (string)($order['ai_output_image_url'] ?? ''),
        ];
        if ($withDesigns) {
            $single['reference_designs'] = $order['reference_designs'] ?? [];
            $single = attachAiStyleGuideMetaPhp($single);
        }
        return [$single];
    }

    // Batch-fetch reference designs across all jobs in this order
    $allRefIds = [];
    foreach ($rows as $r) {
        foreach (parseJsonField($r['reference_design_ids'] ?? null, []) as $did) {
            $idInt = (int)$did;
            if ($idInt > 0) $allRefIds[$idInt] = true;
        }
    }
    $designsById = [];
    if ($withDesigns && !empty($allRefIds)) {
        $ids = array_keys($allRefIds);
        $ph = implode(',', array_fill(0, count($ids), '?'));
        $cols = $forWorkshop
            ? 'id, title, category, carving_style, wood_species, image_url'
            : 'id, title, category, wood_species, image_url';
        $dStmt = $pdo->prepare("SELECT $cols FROM design_catalog WHERE id IN ($ph)");
        $dStmt->execute($ids);
        foreach ($dStmt->fetchAll() as $d) {
            $designsById[(int)$d['id']] = $d;
        }
    }

    $out = [];
    foreach ($rows as $r) {
        $refIds = parseJsonField($r['reference_design_ids'] ?? null, []);
        $refEls = parseJsonField($r['reference_elements'] ?? null, []);
        $customFields = sanitizeCustomFieldEntriesPhp(
            parseJsonField($r['custom_fields_json'] ?? null, []),
            $forWorkshop
        );
        $jobItem = [
            'id' => (int)$r['id'],
            'order_id' => $orderId,
            'job_index' => (int)$r['job_index'],
            'job_code' => (string)($r['job_code'] ?? ''),
            'woodwork_category' => (string)$r['woodwork_category'],
            'width_inches' => $r['width_inches'],
            'height_inches' => $r['height_inches'],
            'frame_section' => (string)$r['frame_section'],
            'door_thickness' => (string)$r['door_thickness'],
            'leaf_type' => (string)$r['leaf_type'],
            'wood_species' => (string)$r['wood_species'],
            'carving_pattern' => (string)($r['carving_pattern'] ?? ''),
            'polish_shade' => (string)$r['polish_shade'],
            'hardware' => (string)($r['hardware'] ?? ''),
            'quantity' => (int)$r['quantity'],
            'job_status' => (string)($r['job_status'] ?? 'pending'),
            'custom_notes' => $forWorkshop ? '' : (string)($r['custom_notes'] ?? ''),
            'workshop_notes' => (string)($r['workshop_notes'] ?? ''),
            'custom_fields' => $customFields,
            'reference_design_ids' => $refIds,
            'reference_elements' => $refEls,
            'ai_output_image_url' => (string)($r['ai_output_image_url'] ?? ''),
        ];
        if ($withDesigns) {
            $refDesigns = [];
            foreach ($refIds as $did) {
                $idInt = (int)$did;
                if (isset($designsById[$idInt])) {
                    $refDesigns[] = $designsById[$idInt];
                }
            }
            $jobItem['reference_designs'] = $refDesigns;
            $jobItem = attachAiStyleGuideMetaPhp($jobItem);
        }
        $out[] = $jobItem;
    }
    return $out;
}

function getOrderJobsMapPhp(PDO $pdo, array $orderIds, bool $forWorkshop = false): array {
    $ids = array_values(array_unique(array_filter(array_map('intval', $orderIds), fn($v) => $v > 0)));
    if (empty($ids)) return [];
    $ph = implode(',', array_fill(0, count($ids), '?'));
    $stmt = $pdo->prepare("SELECT * FROM order_jobs WHERE order_id IN ($ph) ORDER BY order_id ASC, job_index ASC, id ASC");
    $stmt->execute($ids);
    $map = [];
    foreach ($stmt->fetchAll() as $r) {
        $oid = (int)$r['order_id'];
        $r['id'] = (int)$r['id'];
        $r['order_id'] = $oid;
        $r['job_index'] = (int)$r['job_index'];
        $r['quantity'] = (int)$r['quantity'];
        $r['reference_design_ids'] = parseJsonField($r['reference_design_ids'] ?? null, []);
        $r['reference_elements'] = parseJsonField($r['reference_elements'] ?? null, []);
        $r['custom_fields'] = sanitizeCustomFieldEntriesPhp(
            parseJsonField($r['custom_fields_json'] ?? null, []),
            $forWorkshop
        );
        if ($forWorkshop) {
            $r['custom_notes'] = '';
        }
        unset($r['custom_fields_json']);
        $map[$oid][] = $r;
    }
    return $map;
}

function attachOrderRelationsPhp(PDO $pdo, array $order): array {
    $refIds = parseJsonField($order['reference_design_ids'] ?? null, []);
    $refDesigns = [];
    if (count($refIds) > 0) {
        $placeholders = implode(',', array_fill(0, count($refIds), '?'));
        $stmt = $pdo->prepare("SELECT id, title, category, wood_species, image_url FROM design_catalog WHERE id IN ($placeholders)");
        $stmt->execute($refIds);
        $refDesigns = $stmt->fetchAll();
    }

    $hStmt = $pdo->prepare(
        'SELECT h.*, u.name AS updated_by_name, u.role AS updated_by_role
         FROM order_stage_history h
         LEFT JOIN users u ON u.id = h.updated_by
         WHERE h.order_id = ?
         ORDER BY h.created_at ASC'
    );
    $hStmt->execute([$order['id']]);

    $pStmt = $pdo->prepare(
        'SELECT p.*, u.name AS uploaded_by_name
         FROM order_progress_photos p
         LEFT JOIN users u ON u.id = p.uploaded_by
         WHERE p.order_id = ?
         ORDER BY p.created_at DESC'
    );
    $pStmt->execute([$order['id']]);

    $order['reference_design_ids'] = $refIds;
    $order['reference_elements'] = parseJsonField($order['reference_elements'] ?? null, []);
    $order['reference_designs'] = $refDesigns;
    $order['custom_fields'] = sanitizeCustomFieldEntriesPhp(
        parseJsonField($order['custom_fields_json'] ?? null, []),
        false
    );
    $order['jobs'] = getOrderJobsListPhp($pdo, $order, false, true);
    foreach ($order['jobs'] as $idx => $ji) {
        $jiId = (int)($ji['id'] ?? 0);
        $steps = getOrderProcessStepsPhp($pdo, (int)$order['id'], false, $order, $jiId);
        $order['jobs'][$idx]['process_steps'] = $steps;
        $order['jobs'][$idx]['process_summary'] = summarizeProcessProgressPhp($steps);
    }
    $order['job_count'] = count($order['jobs']);
    $order['stage_history'] = $hStmt->fetchAll();
    $order['progress_photos'] = $pStmt->fetchAll();
    $order['process_steps'] = !empty($order['jobs'][0]['process_steps'])
        ? $order['jobs'][0]['process_steps']
        : getOrderProcessStepsPhp($pdo, (int)$order['id'], false, $order);
    $order['process_summary'] = summarizeOrderAllJobsProgressPhp($pdo, (int)$order['id'], false, $order);
    $order['process_planned_count'] = $order['process_summary']['planned_count'];
    $order['red_alert_count'] = $order['process_summary']['red_alert_count'];
    $order['red_alert_steps'] = $order['process_summary']['red_alert_steps'];
    $order['due_today_count'] = $order['process_summary']['due_today_count'];
    $order['due_today_steps'] = $order['process_summary']['due_today_steps'];
    $order['scheduled_notifications'] = getOrderScheduledNotificationsPhp($pdo, (int)$order['id']);
    return attachAiStyleGuideMetaPhp($order);
}

function assertSalesOrderAccessPhp(PDO $pdo, array $authUser, int $orderId): void {
    if ((string)($authUser['role'] ?? '') !== 'sales') {
        return;
    }
    $chk = $pdo->prepare('SELECT sales_user_id FROM orders WHERE id = ? LIMIT 1');
    $chk->execute([$orderId]);
    $row = $chk->fetch();
    if (!$row) {
        jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
    }
    if ((int)($row['sales_user_id'] ?? 0) !== (int)$authUser['id']) {
        jsonResponse(['success' => false, 'message' => 'Access denied: you can only access orders created by you'], 403);
    }
}

function handleOrdersRoutes(string $method, array $segments): void {
    // Fallback aliases so Master Settings & Branches also work even if root index.php hasn't been updated yet
    if (($segments[0] ?? '') === 'master-settings') {
        handleMasterSettingsRoutes($method, array_slice($segments, 1));
        return;
    }
    if (($segments[0] ?? '') === 'branches') {
        handleBranchesRoutes($method, array_slice($segments, 1));
        return;
    }

    $authUser = requireRoles(['admin', 'owner', 'sales']);
    $isSales = ((string)($authUser['role'] ?? '') === 'sales');
    $authUserId = (int)$authUser['id'];
    $pdo = getDb();

    // POST /api/orders/verify-price-code — Alias for verifying Price Unlock Code
    if ($method === 'POST' && ($segments[0] ?? '') === 'verify-price-code') {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can unlock prices'], 403);
        }
        $body = getJsonBody();
        $entered = trim((string)($body['code'] ?? ''));
        if ($entered === '') {
            jsonResponse(['success' => false, 'message' => 'Please enter the Price Unlock Code'], 400);
        }
        ensureMasterSettingsAndBranchesPhp($pdo);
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

    // POST /api/orders/parse-job-sheet — Upload Job Sheet (PDF/Image/Text) and extract Customer + Multi-Job Order Details
    if ($method === 'POST' && ($segments[0] ?? '') === 'parse-job-sheet') {
        $masterSettings = getMasterSettingsPhp($pdo, false, false);
        $isMultipart = !empty($_POST) || !empty($_FILES);
        $body = $isMultipart ? $_POST : getJsonBody();

        $clientExtractedText = trim((string)($body['extracted_text'] ?? $body['raw_text'] ?? ''));
        $jobSheetUrl = '';
        $savedAbsPath = '';
        $ext = '';
        $mimeType = '';

        if (!empty($_FILES['file']) && ($_FILES['file']['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_OK) {
            $origName = (string)($_FILES['file']['name'] ?? 'jobsheet.pdf');
            $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION) ?: 'bin');
            $allowed = ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'bmp', 'tif', 'tiff', 'txt', 'csv'];
            if (!in_array($ext, $allowed, true)) {
                jsonResponse(['success' => false, 'message' => 'Unsupported job sheet file type. Upload PDF, Image (JPG/PNG/WebP), or TXT/CSV.'], 400);
            }
            $targetDir = dirname(__DIR__) . '/uploads/job-sheets';
            if (!is_dir($targetDir)) {
                mkdir($targetDir, 0755, true);
            }
            $fname = 'jobsheet-' . time() . '-' . random_int(1000, 9999) . '.' . $ext;
            $savedAbsPath = "$targetDir/$fname";
            if (!move_uploaded_file($_FILES['file']['tmp_name'], $savedAbsPath)) {
                jsonResponse(['success' => false, 'message' => 'Failed to save uploaded job sheet'], 500);
            }
            $jobSheetUrl = "/uploads/job-sheets/$fname";
            $mimeMap = [
                'pdf' => 'application/pdf',
                'jpg' => 'image/jpeg',
                'jpeg' => 'image/jpeg',
                'png' => 'image/png',
                'webp' => 'image/webp',
                'bmp' => 'image/bmp',
                'tif' => 'image/tiff',
                'tiff' => 'image/tiff',
                'txt' => 'text/plain',
                'csv' => 'text/csv',
            ];
            $mimeType = $mimeMap[$ext] ?? 'application/octet-stream';
        } elseif ($clientExtractedText === '') {
            jsonResponse(['success' => false, 'message' => 'Please upload a Job Sheet file (PDF/Image) or paste Job Sheet text'], 400);
        }

        $extracted = null;
        $methodUsed = 'text_parser';
        $rawText = $clientExtractedText;

        // 1. Try Gemini Vision / Multimodal AI first if API key is configured & file was uploaded
        $geminiKey = getEffectiveGeminiApiKeyPhp($pdo);
        $geminiErr = null;
        if ($savedAbsPath !== '' && $geminiKey !== '' && in_array($ext, ['pdf', 'jpg', 'jpeg', 'png', 'webp'], true)) {
            $geminiRes = tryParseJobSheetWithGeminiPhp($savedAbsPath, $mimeType, $geminiKey, $masterSettings, $clientExtractedText, $geminiErr);
            if ($geminiRes !== null) {
                $extracted = $geminiRes;
                $methodUsed = 'gemini_vision';
                if ($rawText === '' && !empty($geminiRes['raw_text'])) {
                    $rawText = (string)$geminiRes['raw_text'];
                }
            }
        }

        // 2. Fallback to text extraction (client PDF text, pdftotext, pure PHP PDF, tesseract OCR, or TXT/CSV)
        if ($extracted === null) {
            if ($rawText === '' && $savedAbsPath !== '') {
                $rawText = extractTextWithSystemToolsPhp($savedAbsPath, $ext);
                if ($rawText !== '') {
                    $methodUsed = in_array($ext, ['jpg', 'jpeg', 'png', 'webp', 'bmp', 'tif', 'tiff'], true)
                        ? 'tesseract_ocr'
                        : 'pdf_text_parser';
                }
            } elseif ($rawText !== '' && $ext === 'pdf') {
                $methodUsed = 'pdf_text_parser';
            }

            if (trim($rawText) !== '') {
                $extracted = parseJobSheetTextHeuristicPhp($rawText, $masterSettings);
            } else {
                $methodUsed = 'attachment_only';
                $extracted = normalizeExtractedJobSheetPayloadPhp([
                    'customer' => [],
                    'order' => [],
                    'jobs' => [[]],
                ], $masterSettings);
            }
        }

        $note = match ($methodUsed) {
            'gemini_vision' => 'Extracted customer & all jobs automatically using Gemini Vision OCR.',
            'tesseract_ocr' => 'Extracted customer & job details from Job Sheet image using OCR.',
            'pdf_text_parser' => 'Extracted customer & job details from Job Sheet PDF.',
            'text_parser' => 'Extracted customer & job details from Job Sheet text.',
            default => $geminiErr !== null
                ? "Job Sheet attached, but AI OCR failed ($geminiErr). Please verify Gemini API Key or fill rows below."
                : 'Job Sheet attached! AI Image OCR is not enabled yet — add your Gemini API Key in cPanel php_api/config.php (or Admin Panel → Master Settings → AI OCR) to auto-read handwritten Tamil/English job sheets.',
        };

        jsonResponse([
            'success' => true,
            'job_sheet_url' => $jobSheetUrl,
            'extraction_method' => $methodUsed,
            'confidence_note' => $note,
            'raw_text' => $rawText,
            'extracted' => $extracted,
        ]);
    }

    // POST /api/orders/estimate
    if ($method === 'POST' && ($segments[0] ?? '') === 'estimate') {
        $body = getJsonBody();
        $base = (float)($body['base_price'] ?? 28000);
        $w = (float)($body['width_inches'] ?? 36);
        $h = (float)($body['height_inches'] ?? 84);
        $wood = (string)($body['wood_species'] ?? 'Burma Teak');
        $leaf = (string)($body['leaf_type'] ?? 'Single Leaf');
        $hardware = (float)($body['hardware_cost'] ?? 4500);
        $polish = (float)($body['polish_cost'] ?? 3500);
        $carving = (float)($body['carving_cost'] ?? 4000);
        $qty = max(1, (int)($body['quantity'] ?? 1));
        $discount = (float)($body['discount'] ?? 0);
        $advance = (float)($body['advance_amount'] ?? 0);

        $areaSqFt = ($w * $h) / 144.0;
        $areaFactor = max(0.8, $areaSqFt / 21.0);
        $woodMult = getWoodMultiplier($wood);
        $leafMult = ($leaf === 'Double Leaf') ? 1.45 : 1.0;

        $woodworkUnit = (int)round($base * $areaFactor * $woodMult * $leafMult);
        $unitTotal = $woodworkUnit + $hardware + $polish + $carving;
        $subtotal = $unitTotal * $qty;
        $totalCost = max(0, $subtotal - $discount);
        $balance = max(0, $totalCost - $advance);

        jsonResponse([
            'success' => true,
            'estimate' => [
                'area_sqft' => round($areaSqFt, 2),
                'wood_multiplier' => $woodMult,
                'woodwork_unit_cost' => $woodworkUnit,
                'unit_total' => $unitTotal,
                'subtotal' => $subtotal,
                'discount' => $discount,
                'total_cost' => $totalCost,
                'advance_amount' => $advance,
                'balance_amount' => $balance,
            ],
        ]);
    }

    // POST / PATCH /api/orders/bulk-price — Admin / Owner updates Total & Advance for multiple orders at once
    if (in_array($method, ['POST', 'PATCH', 'PUT'], true) && ($segments[0] ?? '') === 'bulk-price') {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can bulk-update order prices'], 403);
        }
        $body = getJsonBody();
        $items = [];
        if (!empty($body['items']) && is_array($body['items'])) {
            $items = $body['items'];
        } elseif (!empty($body['order_ids']) && is_array($body['order_ids'])) {
            $hasTotal = array_key_exists('total_cost', $body) && $body['total_cost'] !== '' && $body['total_cost'] !== null;
            $hasAdv = array_key_exists('advance_amount', $body) && $body['advance_amount'] !== '' && $body['advance_amount'] !== null;
            if (!$hasTotal && !$hasAdv) {
                jsonResponse(['success' => false, 'message' => 'Enter Total Cost or Advance Amount to apply'], 400);
            }
            foreach ($body['order_ids'] as $oid) {
                $oidInt = (int)$oid;
                if ($oidInt > 0) {
                    $entry = ['order_id' => $oidInt];
                    if ($hasTotal) $entry['total_cost'] = (float)$body['total_cost'];
                    if ($hasAdv) $entry['advance_amount'] = (float)$body['advance_amount'];
                    $items[] = $entry;
                }
            }
        }

        if (empty($items)) {
            jsonResponse(['success' => false, 'message' => 'Select at least one order to update price'], 400);
        }

        $updatedCount = 0;
        $selStmt = $pdo->prepare('SELECT id, job_id, total_cost, advance_amount, current_stage FROM orders WHERE id = ? LIMIT 1');
        $updStmt = $pdo->prepare('UPDATE orders SET total_cost = ?, advance_amount = ?, balance_amount = ? WHERE id = ?');
        $histStmt = $pdo->prepare(
            'INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker)
             VALUES (?, ?, ?, ?, ?, 0)'
        );

        $pdo->beginTransaction();
        try {
            foreach ($items as $it) {
                if (!is_array($it)) continue;
                $oid = (int)($it['order_id'] ?? $it['id'] ?? 0);
                if ($oid <= 0) continue;
                $selStmt->execute([$oid]);
                $ord = $selStmt->fetch();
                if (!$ord) continue;

                $newTotal = array_key_exists('total_cost', $it) && $it['total_cost'] !== '' && $it['total_cost'] !== null
                    ? max(0, (float)$it['total_cost'])
                    : (float)$ord['total_cost'];
                $newAdv = array_key_exists('advance_amount', $it) && $it['advance_amount'] !== '' && $it['advance_amount'] !== null
                    ? max(0, (float)$it['advance_amount'])
                    : (float)$ord['advance_amount'];
                $newBal = max(0, $newTotal - $newAdv);

                $updStmt->execute([$newTotal, $newAdv, $newBal, $oid]);
                $histStmt->execute([
                    $oid,
                    (int)$ord['current_stage'],
                    'Bulk Price Updated',
                    (int)$authUser['id'],
                    sprintf('Bulk price updated: Total ₹%s • Advance ₹%s • Balance ₹%s', number_format($newTotal, 0), number_format($newAdv, 0), number_format($newBal, 0)),
                ]);
                $updatedCount++;
            }
            $pdo->commit();
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            jsonResponse(['success' => false, 'message' => 'Failed to save bulk price: ' . $e->getMessage()], 500);
        }

        jsonResponse([
            'success' => true,
            'message' => "Price updated for $updatedCount order(s).",
            'updated_count' => $updatedCount,
        ]);
    }

    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

    // PATCH / POST /api/orders/:id/delivery — Update Half Delivery / Full Delivery / Pending status
    if (in_array($method, ['PATCH', 'POST', 'PUT'], true) && $id !== null && ($segments[1] ?? '') === 'delivery') {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner', 'production'], true)) {
            jsonResponse(['success' => false, 'message' => 'Permission denied to update delivery status'], 403);
        }
        $chk = $pdo->prepare('SELECT id, job_id, quantity, current_stage FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        $ord = $chk->fetch();
        if (!$ord) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }

        $body = getJsonBody();
        $rawStatus = strtolower(trim((string)($body['delivery_status'] ?? '')));
        $allowedStatuses = ['pending', 'half_delivery', 'full_delivery'];
        if (!in_array($rawStatus, $allowedStatuses, true)) {
            jsonResponse(['success' => false, 'message' => 'Invalid delivery_status (use pending, half_delivery, or full_delivery)'], 400);
        }

        $totalQty = max(1, (int)($ord['quantity'] ?? 1));
        if ($rawStatus === 'full_delivery') {
            $delQty = array_key_exists('delivered_qty', $body) && is_numeric($body['delivered_qty'])
                ? max(1, (int)$body['delivered_qty'])
                : $totalQty;
        } elseif ($rawStatus === 'pending') {
            $delQty = 0;
        } else {
            $delQty = array_key_exists('delivered_qty', $body) && is_numeric($body['delivered_qty'])
                ? max(0, (int)$body['delivered_qty'])
                : 0;
        }
        $delNotes = trim((string)($body['delivery_notes'] ?? ''));

        $pdo->prepare(
            'UPDATE orders
             SET delivery_status = ?,
                 delivered_qty = ?,
                 delivery_notes = ?,
                 delivery_updated_at = NOW()
             WHERE id = ?'
        )->execute([
            $rawStatus,
            $delQty,
            $delNotes !== '' ? substr($delNotes, 0, 255) : null,
            $id,
        ]);

        $label = $rawStatus === 'full_delivery'
            ? 'Full Delivery'
            : ($rawStatus === 'half_delivery' ? 'Half Delivery' : 'Delivery Pending');
        $note = "Delivery Status updated: $label"
            . ($delQty > 0 ? " (Qty: $delQty/$totalQty)" : '')
            . ($delNotes !== '' ? " — $delNotes" : '');
        $pdo->prepare(
            'INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker)
             VALUES (?, ?, ?, ?, ?, 0)'
        )->execute([$id, (int)$ord['current_stage'], $label, (int)$authUser['id'], $note]);

        $get = $pdo->prepare(
            'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                    u.name AS sales_user_name, pu.name AS assigned_production_user_name,
                    DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left
             FROM orders o
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users u ON u.id = o.sales_user_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ? LIMIT 1'
        );
        $get->execute([$id]);
        $updatedDeliveryOrder = $get->fetch();
        if ($updatedDeliveryOrder) {
            notifyDeliveryStatusUpdatedPhp($pdo, $updatedDeliveryOrder, $rawStatus, $delQty, $delNotes);
        }
        jsonResponse([
            'success' => true,
            'message' => "$label updated",
            'order' => attachOrderRelationsPhp($pdo, $updatedDeliveryOrder),
        ]);
    }

    // PATCH / POST / PUT /api/orders/:id/report-details — Update Readymade Report fields (Incharge, Branch, Order No, Hold, Process Details) from Order View
    if (in_array($method, ['PATCH', 'POST', 'PUT'], true) && $id !== null && ($segments[1] ?? '') === 'report-details') {
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $chk = $pdo->prepare('SELECT id, job_id, current_stage FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        $ord = $chk->fetch();
        if (!$ord) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }

        $body = getJsonBody();
        $fields = [];
        $params = [];

        if (array_key_exists('incharge_name', $body)) {
            $v = trim((string)$body['incharge_name']);
            $fields[] = 'incharge_name = ?';
            $params[] = $v !== '' ? substr($v, 0, 120) : null;
        }
        if (array_key_exists('report_order_no', $body)) {
            $v = trim((string)$body['report_order_no']);
            $fields[] = 'report_order_no = ?';
            $params[] = $v !== '' ? substr($v, 0, 80) : null;
        }
        if (array_key_exists('report_order_date', $body)) {
            $rawD = trim((string)$body['report_order_date']);
            $fields[] = 'report_order_date = ?';
            $params[] = preg_match('/^\d{4}-\d{2}-\d{2}$/', $rawD) ? $rawD : null;
        }
        if (array_key_exists('expected_delivery_date', $body)) {
            $rawDel = trim((string)$body['expected_delivery_date']);
            if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $rawDel)) {
                $fields[] = 'expected_delivery_date = ?';
                $params[] = $rawDel;
            }
        }
        if (array_key_exists('delivery_hold_status', $body)) {
            $hs = strtolower(trim((string)$body['delivery_hold_status']));
            if (!in_array($hs, ['none', 'date_hold', 'hold_only'], true)) {
                $hs = 'none';
            }
            $fields[] = 'delivery_hold_status = ?';
            $params[] = $hs;
        }
        if (array_key_exists('process_details_note', $body)) {
            $pd = trim((string)$body['process_details_note']);
            $fields[] = 'process_details_note = ?';
            $params[] = $pd !== '' ? substr($pd, 0, 500) : null;
        }
        if (array_key_exists('process_details_highlight', $body)) {
            $fields[] = 'process_details_highlight = ?';
            $params[] = !empty($body['process_details_highlight']) ? 1 : 0;
        }
        if (array_key_exists('branch_id', $body) && $body['branch_id'] !== '' && $body['branch_id'] !== null) {
            $bid = (int)$body['branch_id'];
            $bStmt = $pdo->prepare('SELECT id, name FROM branches WHERE id = ? LIMIT 1');
            $bStmt->execute([$bid]);
            $bRow = $bStmt->fetch();
            if ($bRow) {
                $fields[] = 'branch_id = ?';
                $params[] = (int)$bRow['id'];
                $fields[] = 'branch_name = ?';
                $params[] = (string)$bRow['name'];
            }
        } elseif (array_key_exists('branch_name', $body)) {
            $bn = trim((string)$body['branch_name']);
            $fields[] = 'branch_name = ?';
            $params[] = $bn !== '' ? substr($bn, 0, 120) : null;
        }

        if (empty($fields)) {
            jsonResponse(['success' => false, 'message' => 'No report details provided to update'], 400);
        }

        $params[] = $id;
        $pdo->prepare('UPDATE orders SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);

        $get = $pdo->prepare(
            'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                    u.name AS sales_user_name, pu.name AS assigned_production_user_name,
                    DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left
             FROM orders o
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users u ON u.id = o.sales_user_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ? LIMIT 1'
        );
        $get->execute([$id]);
        jsonResponse([
            'success' => true,
            'message' => 'Report details updated successfully',
            'order' => attachOrderRelationsPhp($pdo, $get->fetch()),
        ]);
    }

    // GET /api/orders/:id/pricing — Admin / Owner fetches saved order pricing breakdown + master rate card
    if ($method === 'GET' && $id !== null && ($segments[1] ?? '') === 'pricing' && !isset($segments[2])) {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can view order pricing'], 403);
        }
        $chk = $pdo->prepare('SELECT id FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        if (!$chk->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }
        jsonResponse([
            'success' => true,
            'estimate' => getOrderPricingEstimatePhp($pdo, $id),
            'settings' => getPricingSettingsPhp($pdo),
        ]);
    }

    // PUT / POST / PATCH /api/orders/:id/pricing — Admin / Owner saves multi-size estimate & syncs order totals
    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $id !== null && ($segments[1] ?? '') === 'pricing' && !isset($segments[2])) {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can save order pricing'], 403);
        }
        $body = getJsonBody();
        $saved = saveOrderPricingEstimatePhp($pdo, $id, $body, (int)$authUser['id']);
        jsonResponse([
            'success' => true,
            'message' => 'Order pricing & quotation saved successfully',
            'estimate' => $saved,
        ]);
    }

    // POST / PUT / PATCH /api/orders/:id/process-schedule — Production Team or Admin sets process dates & notification preferences for processes 6..36 (per job_item_id)
    if (in_array($method, ['POST', 'PUT', 'PATCH'], true) && $id !== null && ($segments[1] ?? '') === 'process-schedule') {
        $role = (string)($authUser['role'] ?? '');
        if (!in_array($role, ['production', 'admin'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Production Team or Admin can set process dates'], 403);
        }
        if ($role === 'production') {
            $pChk = $pdo->prepare('SELECT is_dispatched, assigned_production_user_id FROM orders WHERE id = ? LIMIT 1');
            $pChk->execute([$id]);
            $pRow = $pChk->fetch();
            if (!$pRow || empty($pRow['is_dispatched']) || (int)($pRow['assigned_production_user_id'] ?? 0) !== (int)$authUser['id']) {
                jsonResponse(['success' => false, 'message' => 'Access denied: this job is not assigned to you'], 403);
            }
        }
        $chk = $pdo->prepare('SELECT id FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        if (!$chk->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }

        $body = getJsonBody();
        $jobItemId = (int)($body['job_item_id'] ?? 0);
        $stepsInput = [];
        if (!empty($body['steps']) && is_array($body['steps'])) {
            $stepsInput = $body['steps'];
        } elseif (!empty($body['s_no'])) {
            $stepsInput = [$body];
        } else {
            jsonResponse(['success' => false, 'message' => 'steps array is required'], 400);
        }

        try {
            $summary = saveOrderProcessSchedulePhp($pdo, $id, $stepsInput, (int)$authUser['id'], $jobItemId);
            syncDeliveryNotificationsPhp($pdo);
        } catch (InvalidArgumentException $ie) {
            jsonResponse(['success' => false, 'message' => $ie->getMessage()], 400);
        }

        $get = $pdo->prepare(
            'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                    u.name AS sales_user_name, pu.name AS assigned_production_user_name,
                    DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left
             FROM orders o
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users u ON u.id = o.sales_user_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ? LIMIT 1'
        );
        $get->execute([$id]);
        $updatedOrder = $get->fetch();
        jsonResponse([
            'success' => true,
            'message' => 'Process dates & notification schedule saved',
            'summary' => $summary,
            'order' => attachOrderRelationsPhp($pdo, $updatedOrder),
        ]);
    }

    // GET /api/orders/:id/notifications — List scheduled custom notifications for an order
    if ($method === 'GET' && $id !== null && ($segments[1] ?? '') === 'notifications' && !isset($segments[2])) {
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        jsonResponse([
            'success' => true,
            'scheduled_notifications' => getOrderScheduledNotificationsPhp($pdo, $id),
        ]);
    }

    // POST /api/orders/:id/notifications — Sales/Admin creates a scheduled notification for a date (to Production Team & Owner App)
    if ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'notifications' && !isset($segments[2])) {
        if (!in_array((string)($authUser['role'] ?? ''), ['sales', 'admin'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Sales Team or Admin can create order notifications'], 403);
        }
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $chk = $pdo->prepare('SELECT id, job_id FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        $ord = $chk->fetch();
        if (!$ord) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }

        $body = getJsonBody();
        $notifyDateIso = parseProcessDateToIsoPhp((string)($body['notify_date'] ?? ''));
        if ($notifyDateIso === null) {
            jsonResponse(['success' => false, 'message' => 'Valid notification date (YYYY-MM-DD) is required'], 400);
        }

        $processSno = !empty($body['process_s_no']) ? (int)$body['process_s_no'] : null;
        if ($processSno !== null && ($processSno < 6 || $processSno > 36)) {
            $processSno = null;
        }
        $processName = trim((string)($body['process_name'] ?? ''));
        if ($processSno !== null && $processName === '' && isset(TRACKABLE_PROCESS_STEPS[$processSno])) {
            $processName = TRACKABLE_PROCESS_STEPS[$processSno];
        }

        $title = trim((string)($body['title'] ?? ''));
        if ($title === '') {
            $title = $processName !== '' ? "Process Reminder: $processName" : "Scheduled Reminder";
        }
        $message = trim((string)($body['message'] ?? ''));
        if ($message === '') {
            $message = $processName !== ''
                ? "Scheduled reminder for $processName on " . formatProcessShortDatePhp($notifyDateIso) . ". Please complete before 9:00 PM."
                : "Scheduled order reminder for " . formatProcessShortDatePhp($notifyDateIso) . ".";
        }

        $sendProd = array_key_exists('send_to_production', $body) ? (!empty($body['send_to_production']) ? 1 : 0) : 1;
        $sendOwner = array_key_exists('send_to_owner', $body) ? (!empty($body['send_to_owner']) ? 1 : 0) : 1;
        if (!$sendProd && !$sendOwner) {
            jsonResponse(['success' => false, 'message' => 'Select at least one recipient (Production Team or Owner App)'], 400);
        }

        $ins = $pdo->prepare(
            'INSERT INTO order_scheduled_notifications
               (order_id, process_s_no, process_name, notify_date, title, message, send_to_production, send_to_owner, created_by)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $ins->execute([
            $id,
            $processSno,
            $processName !== '' ? $processName : null,
            $notifyDateIso,
            $title,
            $message,
            $sendProd,
            $sendOwner,
            (int)$authUser['id'],
        ]);
        $createdId = (int)$pdo->lastInsertId();

        // Sync immediately so notifications scheduled for today (or earlier) send right away!
        syncDeliveryNotificationsPhp($pdo);

        $getStmt = $pdo->prepare('SELECT * FROM order_scheduled_notifications WHERE id = ? LIMIT 1');
        $getStmt->execute([$createdId]);
        $created = $getStmt->fetch();

        jsonResponse([
            'success' => true,
            'message' => !empty($created['is_sent'])
                ? 'Notification created and sent immediately to selected teams!'
                : "Notification scheduled for $notifyDateIso!",
            'notification' => $created,
            'scheduled_notifications' => getOrderScheduledNotificationsPhp($pdo, $id),
        ], 201);
    }

    // DELETE /api/orders/:id/notifications/:notifId (or POST .../delete)
    if (
        $id !== null &&
        ($segments[1] ?? '') === 'notifications' &&
        isset($segments[2]) &&
        is_numeric($segments[2]) &&
        ($method === 'DELETE' || ($method === 'POST' && ($segments[3] ?? '') === 'delete'))
    ) {
        if (!in_array((string)($authUser['role'] ?? ''), ['sales', 'admin'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Sales Team or Admin can remove scheduled notifications'], 403);
        }
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $notifId = (int)$segments[2];
        $pdo->prepare('DELETE FROM order_scheduled_notifications WHERE id = ? AND order_id = ?')->execute([$notifId, $id]);
        jsonResponse([
            'success' => true,
            'message' => 'Scheduled notification removed',
            'scheduled_notifications' => getOrderScheduledNotificationsPhp($pdo, $id),
        ]);
    }

    // POST /api/orders/:id/dispatch
    if ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'dispatch') {
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();
        $fields = ['is_dispatched = 1'];
        $params = [];
        if (array_key_exists('assigned_production_user_id', $body)) {
            $fields[] = 'assigned_production_user_id = ?';
            $params[] = !empty($body['assigned_production_user_id']) ? (int)$body['assigned_production_user_id'] : null;
        }
        if (array_key_exists('production_place', $body)) {
            $place = trim((string)($body['production_place'] ?? ''));
            $fields[] = 'production_place = ?';
            $params[] = $place !== '' ? $place : null;
        }
        $params[] = $id;
        $pdo->prepare('UPDATE orders SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);
        $pdo->prepare('INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes) VALUES (?, 1, ?, ?, ?)')
            ->execute([$id, getStageName(1), $authUser['id'], 'Dispatched to Production Team Workshop']);

        $get = $pdo->prepare(
            'SELECT o.*, pu.name AS assigned_production_user_name
             FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ?'
        );
        $get->execute([$id]);
        $dispatched = $get->fetch();
        if ($dispatched) {
            notifyOrderAssignedPhp($pdo, $dispatched);
            syncDeliveryNotificationsPhp($pdo);
        }
        jsonResponse(['success' => true, 'message' => 'Job dispatched to Production Team', 'order' => $dispatched]);
    }

    // GET /api/orders
    if ($method === 'GET' && $id === null) {
        $sql = 'SELECT o.*,
                       c.name AS customer_name,
                       c.mobile AS customer_mobile,
                       c.delivery_address AS customer_address,
                       u.name AS sales_user_name,
                       pu.name AS assigned_production_user_name,
                       DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left,
                       (SELECT COUNT(*) FROM order_process_steps s WHERE s.order_id = o.id AND s.s_no >= 6 AND s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-") AS process_done_count,
                       COALESCE((SELECT MAX(h.created_at) FROM order_stage_history h WHERE h.order_id = o.id), o.updated_at) AS last_progress_at,
                       CASE
                         WHEN o.current_stage = 8 THEN COALESCE(
                           (SELECT MAX(h.created_at) FROM order_stage_history h WHERE h.order_id = o.id AND h.stage_number = 8),
                           o.updated_at
                         )
                         ELSE NULL
                       END AS completed_at
                FROM orders o
                JOIN customers c ON c.id = o.customer_id
                LEFT JOIN users u ON u.id = o.sales_user_id
                LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
                WHERE 1=1';
        $params = [];

        // Sales team members strictly see ONLY orders created by themselves
        if ($isSales) {
            $sql .= ' AND o.sales_user_id = ?';
            $params[] = $authUserId;
        }

        if (!empty($_GET['search'])) {
            $sql .= ' AND (o.job_id LIKE ? OR o.branch_name LIKE ? OR c.name LIKE ? OR c.mobile LIKE ? OR o.woodwork_category LIKE ? OR o.wood_species LIKE ? OR o.production_place LIKE ? OR pu.name LIKE ?)';
            $like = '%' . trim($_GET['search']) . '%';
            array_push($params, $like, $like, $like, $like, $like, $like, $like, $like);
        }
        if (!empty($_GET['stage']) && $_GET['stage'] !== 'all') {
            $sql .= ' AND o.current_stage = ?';
            $params[] = (int)$_GET['stage'];
        }
        if (!empty($_GET['branch_id']) && $_GET['branch_id'] !== 'all') {
            $sql .= ' AND o.branch_id = ?';
            $params[] = (int)$_GET['branch_id'];
        }
        if (!empty($_GET['date_from'])) {
            $sql .= ' AND DATE(o.created_at) >= ?';
            $params[] = $_GET['date_from'];
        }
        if (!empty($_GET['date_to'])) {
            $sql .= ' AND DATE(o.created_at) <= ?';
            $params[] = $_GET['date_to'];
        }
        if (!empty($_GET['delivery_date'])) {
            $sql .= ' AND o.expected_delivery_date = ?';
            $params[] = $_GET['delivery_date'];
        }
        if (($_GET['pending_only'] ?? '') === 'true') {
            $sql .= ' AND o.current_stage < 8';
        }
        if (($_GET['completed_only'] ?? '') === 'true') {
            $sql .= ' AND o.current_stage = 8';
        }
        if (($_GET['due_reached_only'] ?? '') === 'true' || ($_GET['delayed_only'] ?? '') === 'true') {
            $sql .= ' AND o.expected_delivery_date <= CURDATE() AND o.current_stage < 8';
        }
        if (($_GET['due_soon_only'] ?? '') === 'true') {
            $sql .= ' AND o.expected_delivery_date > CURDATE() AND DATEDIFF(o.expected_delivery_date, CURDATE()) <= 2 AND o.current_stage < 8';
        }
        if (($_GET['blocker_only'] ?? '') === 'true') {
            $sql .= ' AND o.has_blocker = 1';
        }

        $sql .= ' ORDER BY o.created_at DESC';
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();

        syncDeliveryNotificationsPhp($pdo);
        $orderIds = array_column($rows, 'id');
        $alertMap = getOrderRedAlertMapPhp($pdo, $orderIds);
        $jobsMap = getOrderJobsMapPhp($pdo, $orderIds, false);
        $jobProgMap = function_exists('getOrderJobsProgressSummaryMapPhp') ? getOrderJobsProgressSummaryMapPhp($pdo, $orderIds) : [];
        $trackablePerJob = count(TRACKABLE_PROCESS_STEPS);
        $firstStepKey = array_key_first(TRACKABLE_PROCESS_STEPS);
        $defaultFirstStep = '#' . $firstStepKey . ' ' . TRACKABLE_PROCESS_STEPS[$firstStepKey];
        $redAlertOnly = ($_GET['red_alert_only'] ?? '') === 'true';

        $today = date('Y-m-d');
        $filtered = [];
        foreach ($rows as $r) {
            $r['reference_design_ids'] = parseJsonField($r['reference_design_ids'] ?? null, []);
            $r['reference_elements'] = parseJsonField($r['reference_elements'] ?? null, []);
            $r['custom_fields'] = sanitizeCustomFieldEntriesPhp(
                parseJsonField($r['custom_fields_json'] ?? null, []),
                false
            );
            $oid = (int)$r['id'];
            if (!empty($jobsMap[$oid])) {
                $r['jobs'] = $jobsMap[$oid];
            } else {
                $r['jobs'] = [[
                    'id' => null,
                    'order_id' => $oid,
                    'job_index' => 1,
                    'job_code' => (string)($r['job_id'] ?? ''),
                    'woodwork_category' => (string)($r['woodwork_category'] ?? 'Door'),
                    'width_inches' => $r['width_inches'] ?? 36,
                    'height_inches' => $r['height_inches'] ?? 84,
                    'frame_section' => (string)($r['frame_section'] ?? '5 x 3 inch'),
                    'door_thickness' => (string)($r['door_thickness'] ?? '1.75 inch (45mm)'),
                    'leaf_type' => (string)($r['leaf_type'] ?? 'Single Leaf'),
                    'wood_species' => (string)($r['wood_species'] ?? 'Burma Teak'),
                    'carving_pattern' => (string)($r['carving_pattern'] ?? ''),
                    'polish_shade' => (string)($r['polish_shade'] ?? 'Natural Teak Matte'),
                    'hardware' => (string)($r['hardware'] ?? ''),
                    'quantity' => (int)($r['quantity'] ?? 1),
                    'job_status' => 'pending',
                    'custom_notes' => (string)($r['custom_notes'] ?? ''),
                    'workshop_notes' => (string)($r['workshop_notes'] ?? ''),
                    'custom_fields' => $r['custom_fields'],
                    'reference_design_ids' => $r['reference_design_ids'],
                    'reference_elements' => $r['reference_elements'],
                    'ai_output_image_url' => (string)($r['ai_output_image_url'] ?? ''),
                ]];
            }
            $r['job_count'] = count($r['jobs']);
            $jobCountForOrder = $r['job_count'];
            foreach ($r['jobs'] as &$ji) {
                $jiId = (int)($ji['id'] ?? 0);
                $jp = $jobProgMap[$oid][$jiId] ?? ($jobCountForOrder === 1 ? ($jobProgMap[$oid][0] ?? null) : null);
                $ji['total_steps'] = $jp ? (int)$jp['total_steps'] : $trackablePerJob;
                $ji['done_steps'] = $jp ? (int)$jp['done_steps'] : 0;
                $ji['pending_steps'] = $jp ? (int)$jp['pending_steps'] : $trackablePerJob;
                $ji['planned_steps'] = $jp ? (int)$jp['planned_steps'] : 0;
                $ji['red_alert_count'] = $jp ? (int)$jp['red_alert_count'] : 0;
                $ji['next_pending_step'] = $jp && $jp['next_pending_step'] !== null ? $jp['next_pending_step'] : $defaultFirstStep;
                $ji['last_update_step'] = $jp ? $jp['last_update_step'] : null;
                $ji['last_update_at'] = $jp && !empty($jp['last_update_at']) ? $jp['last_update_at'] : ($ji['updated_at'] ?? null);
                $ji['last_update_status'] = $jp ? (string)$jp['last_update_status'] : 'Pending';
            }
            unset($ji);
            $stageNum = (int)$r['current_stage'];
            $isPending = $stageNum < 8;
            $isReached = $isPending && ($r['expected_delivery_date'] <= $today);
            $daysLeft = (int)($r['days_left'] ?? 0);
            $r['is_pending'] = $isPending;
            $r['is_delivery_reached'] = $isReached;
            $r['is_delayed'] = $isReached;
            $r['is_due_soon'] = $isPending && !$isReached && $daysLeft <= 2;
            $r['process_total_steps'] = count(TRACKABLE_PROCESS_STEPS);

            $am = $alertMap[(int)$r['id']] ?? null;
            $r['process_planned_count'] = $am ? $am['process_planned_count'] : 0;
            $r['red_alert_count'] = $am ? $am['red_alert_count'] : 0;
            $r['red_alert_steps'] = $am ? $am['red_alert_steps'] : [];
            $r['due_today_count'] = $am ? $am['due_today_count'] : 0;
            $r['due_today_steps'] = $am ? $am['due_today_steps'] : [];

            if ($redAlertOnly && $r['red_alert_count'] <= 0) {
                continue;
            }
            $filtered[] = $r;
        }
        jsonResponse(['success' => true, 'orders' => $filtered]);
    }

    // GET /api/orders/:id
    if ($method === 'GET' && $id !== null && !isset($segments[1])) {
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $stmt = $pdo->prepare(
            'SELECT o.*,
                    c.name AS customer_name,
                    c.mobile AS customer_mobile,
                    c.delivery_address AS customer_address,
                    u.name AS sales_user_name,
                    pu.name AS assigned_production_user_name,
                    DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left
             FROM orders o
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users u ON u.id = o.sales_user_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ? LIMIT 1'
        );
        $stmt->execute([$id]);
        $order = $stmt->fetch();
        if (!$order) jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        jsonResponse(['success' => true, 'order' => attachOrderRelationsPhp($pdo, $order)]);
    }

    // POST /api/orders
    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        ensureMasterSettingsAndBranchesPhp($pdo);
        $pdo->beginTransaction();
        try {
            $customerId = !empty($body['customer_id']) ? (int)$body['customer_id'] : null;
            if (!$customerId) {
                $custName = trim((string)($body['customer_name'] ?? ''));
                $cleanMobile = preg_replace('/\D/', '', (string)($body['customer_mobile'] ?? ''));
                $address = (string)($body['delivery_address'] ?? '');

                if (!$custName || strlen($cleanMobile) < 10) {
                    $pdo->rollBack();
                    jsonResponse(['success' => false, 'message' => 'Customer name and valid 10-digit mobile number are required'], 400);
                }

                $chk = $pdo->prepare('SELECT id FROM customers WHERE mobile = ? LIMIT 1');
                $chk->execute([$cleanMobile]);
                $ex = $chk->fetch();
                if ($ex) {
                    $customerId = (int)$ex['id'];
                    $pdo->prepare('UPDATE customers SET name = ?, delivery_address = ? WHERE id = ?')
                        ->execute([$custName, $address, $customerId]);
                } else {
                    $cIns = $pdo->prepare('INSERT INTO customers (name, mobile, delivery_address, created_by) VALUES (?, ?, ?, ?)');
                    $cIns->execute([$custName, $cleanMobile, $address, $authUser['id']]);
                    $customerId = (int)$pdo->lastInsertId();
                }
            } else {
                // Verify existing customer exists (and optionally update delivery address if explicitly provided)
                $cChk = $pdo->prepare('SELECT id, delivery_address FROM customers WHERE id = ? LIMIT 1');
                $cChk->execute([$customerId]);
                $custRow = $cChk->fetch();
                if (!$custRow) {
                    $pdo->rollBack();
                    jsonResponse(['success' => false, 'message' => 'Selected customer not found'], 404);
                }
                if (array_key_exists('delivery_address', $body) && trim((string)$body['delivery_address']) !== '') {
                    $pdo->prepare('UPDATE customers SET delivery_address = ? WHERE id = ?')
                        ->execute([trim((string)$body['delivery_address']), $customerId]);
                }
            }

            // Resolve Branch & Per-Branch Order ID Prefix
            $branchId = !empty($body['branch_id']) ? (int)$body['branch_id'] : null;
            $reqBranchName = trim((string)($body['branch_name'] ?? ''));
            $reqBranchPrefix = trim((string)($body['branch_order_prefix'] ?? ''));
            $createBranchIfMissing = !empty($body['create_branch_if_missing']);
            $branchName = null;
            $orderPrefix = 'SUW';
            $bRow = null;
            if ($branchId !== null) {
                $bStmt = $pdo->prepare('SELECT id, name, order_prefix FROM branches WHERE id = ? LIMIT 1');
                $bStmt->execute([$branchId]);
                $bRow = $bStmt->fetch();
            }
            if (!$bRow && $reqBranchName !== '') {
                $bNameStmt = $pdo->prepare('SELECT id, name, order_prefix FROM branches WHERE LOWER(TRIM(name)) = LOWER(?) LIMIT 1');
                $bNameStmt->execute([$reqBranchName]);
                $bRow = $bNameStmt->fetch();
                if (!$bRow && $createBranchIfMissing) {
                    $bRow = ensureBranchByNamePhp($pdo, $reqBranchName, $reqBranchPrefix, (int)($authUser['id'] ?? 0));
                }
            }
            if (!$bRow) {
                $bRow = $pdo->query('SELECT id, name, order_prefix FROM branches WHERE is_active = 1 ORDER BY sort_order ASC, id ASC LIMIT 1')->fetch();
            }
            if ($bRow) {
                $branchId = (int)$bRow['id'];
                $branchName = (string)$bRow['name'];
                $normPfx = normalizeBranchOrderPrefixPhp((string)$bRow['order_prefix']);
                if ($normPfx !== '') {
                    $orderPrefix = $normPfx;
                }
            } else {
                $branchId = null;
            }

            $year = date('Y');
            $cntStmt = $pdo->prepare("SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(job_id, '-', -1) AS UNSIGNED)), 0) AS max_num FROM orders WHERE job_id LIKE ?");
            $cntStmt->execute(["$orderPrefix-$year-%"]);
            $nextNum = ((int)($cntStmt->fetch()['max_num'] ?? 0)) + 1;
            $jobId = sprintf('%s-%s-%04d', $orderPrefix, $year, $nextNum);
            $uniqChk = $pdo->prepare('SELECT id FROM orders WHERE job_id = ? LIMIT 1');
            while (true) {
                $uniqChk->execute([$jobId]);
                if (!$uniqChk->fetch()) break;
                $nextNum++;
                $jobId = sprintf('%s-%s-%04d', $orderPrefix, $year, $nextNum);
            }

            // Normalize Jobs array (multi-job order OR single-job fallback) while honoring Admin Master Settings
            $masterSettings = getMasterSettingsPhp($pdo, false, false);
            $activeFieldMap = [];
            foreach (($masterSettings['order_form_fields'] ?? []) as $mf) {
                if (is_array($mf) && !empty($mf['field_key'])) {
                    $activeFieldMap[(string)$mf['field_key']] = !empty($mf['is_active']);
                }
            }
            $isFieldActive = fn(string $key): bool => !array_key_exists($key, $activeFieldMap) || $activeFieldMap[$key];
            $pickJobField = function (array $jobArr, string $key, string $fallback = '') use ($isFieldActive): string {
                if (!$isFieldActive($key)) {
                    return '';
                }
                if (array_key_exists($key, $jobArr)) {
                    return trim((string)($jobArr[$key] ?? ''));
                }
                return $fallback;
            };

            $rawJobs = is_array($body['jobs'] ?? null) && count($body['jobs']) > 0 ? $body['jobs'] : [$body];
            $normalizedJobs = [];
            foreach ($rawJobs as $idx => $j) {
                if (!is_array($j)) continue;
                $jNotes = $isFieldActive('custom_notes') ? trim((string)($j['custom_notes'] ?? '')) : '';
                $jWNotes = $isFieldActive('custom_notes') ? trim((string)($j['workshop_notes'] ?? $jNotes)) : '';
                $jCustomFields = sanitizeCustomFieldEntriesPhp($j['custom_fields'] ?? [], false);
                $normalizedJobs[] = [
                    'job_index' => count($normalizedJobs) + 1,
                    'woodwork_category' => trim((string)($j['woodwork_category'] ?? 'Door')) ?: 'Door',
                    'width_inches' => (float)($j['width_inches'] ?? 36),
                    'height_inches' => (float)($j['height_inches'] ?? 84),
                    'frame_section' => $pickJobField($j, 'frame_section', '5 x 3 inch'),
                    'door_thickness' => $pickJobField($j, 'door_thickness', '1.75 inch (45mm)'),
                    'leaf_type' => $pickJobField($j, 'leaf_type', 'Single Leaf'),
                    'wood_species' => $pickJobField($j, 'wood_species', 'Burma Teak'),
                    'carving_pattern' => $pickJobField($j, 'carving_pattern', ''),
                    'polish_shade' => $pickJobField($j, 'polish_shade', 'Natural Teak Matte'),
                    'hardware' => $pickJobField($j, 'hardware', ''),
                    'quantity' => max(1, (int)($j['quantity'] ?? 1)),
                    'custom_notes' => $jNotes,
                    'workshop_notes' => $jWNotes,
                    'custom_fields' => $jCustomFields,
                    'reference_design_ids' => is_array($j['reference_design_ids'] ?? null) ? $j['reference_design_ids'] : [],
                    'reference_elements' => is_array($j['reference_elements'] ?? null) ? $j['reference_elements'] : [],
                    'ai_output_image_url' => trim((string)($j['ai_output_image_url'] ?? '')),
                ];
            }
            if (empty($normalizedJobs)) {
                $pdo->rollBack();
                jsonResponse(['success' => false, 'message' => 'At least one job item is required in an order'], 400);
            }

            $primaryJob = $normalizedJobs[0];
            $totalQty = 0;
            $uniqueCats = [];
            $primaryImage = '';
            foreach ($normalizedJobs as $nj) {
                $totalQty += (int)$nj['quantity'];
                if (!in_array($nj['woodwork_category'], $uniqueCats, true)) {
                    $uniqueCats[] = $nj['woodwork_category'];
                }
                if ($primaryImage === '' && $nj['ai_output_image_url'] !== '') {
                    $primaryImage = $nj['ai_output_image_url'];
                }
            }
            $summaryCategory = count($uniqueCats) === 1
                ? $uniqueCats[0]
                : substr(implode(' + ', $uniqueCats), 0, 95);
            $jobCount = count($normalizedJobs);

            $orderCustomFields = sanitizeCustomFieldEntriesPhp($body['custom_fields'] ?? [], false);
            $jobSheetUrl = trim((string)($body['job_sheet_url'] ?? ''));

            $total = (float)($body['total_cost'] ?? 0);
            $advance = (float)($body['advance_amount'] ?? 0);
            $balance = max(0, $total - $advance);
            $delivery = $body['expected_delivery_date'] ?? date('Y-m-d', strtotime('+14 days'));
            $isDispatched = array_key_exists('is_dispatched', $body) ? ($body['is_dispatched'] ? 1 : 0) : 1;

            $ins = $pdo->prepare(
                'INSERT INTO orders (
                  job_id, branch_id, branch_name, customer_id, sales_user_id,
                  woodwork_category, width_inches, height_inches, frame_section, door_thickness,
                  leaf_type, wood_species, carving_pattern, polish_shade, hardware, quantity, job_count,
                  custom_notes, workshop_notes, custom_fields_json,
                  reference_design_ids, reference_elements, ai_output_image_url, job_sheet_url,
                  total_cost, advance_amount, balance_amount,
                  expected_delivery_date, priority, current_stage, current_stage_name, is_dispatched,
                  assigned_production_user_id, production_place
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?, ?)'
            );
            $ins->execute([
                $jobId,
                $branchId,
                $branchName,
                $customerId,
                $authUser['id'],
                $summaryCategory,
                $primaryJob['width_inches'],
                $primaryJob['height_inches'],
                $primaryJob['frame_section'],
                $primaryJob['door_thickness'],
                $primaryJob['leaf_type'],
                $primaryJob['wood_species'],
                $primaryJob['carving_pattern'],
                $primaryJob['polish_shade'],
                $primaryJob['hardware'],
                $totalQty,
                $jobCount,
                $primaryJob['custom_notes'],
                $primaryJob['workshop_notes'],
                json_encode($orderCustomFields, JSON_UNESCAPED_UNICODE),
                json_encode($primaryJob['reference_design_ids']),
                json_encode($primaryJob['reference_elements'], JSON_UNESCAPED_UNICODE),
                $primaryImage,
                $jobSheetUrl !== '' ? $jobSheetUrl : null,
                $total,
                $advance,
                $balance,
                $delivery,
                trim((string)($body['priority'] ?? 'Normal')) ?: 'Normal',
                getStageName(1),
                $isDispatched,
                !empty($body['assigned_production_user_id']) ? (int)$body['assigned_production_user_id'] : null,
                trim((string)($body['production_place'] ?? '')) !== '' ? trim((string)$body['production_place']) : null,
            ]);
            $orderId = (int)$pdo->lastInsertId();

            $jobIns = $pdo->prepare(
                'INSERT INTO order_jobs (
                  order_id, job_index, job_code, woodwork_category,
                  width_inches, height_inches, frame_section, door_thickness,
                  leaf_type, wood_species, carving_pattern, polish_shade, hardware, quantity,
                  custom_notes, workshop_notes, custom_fields_json,
                  reference_design_ids, reference_elements, ai_output_image_url
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
            );
            foreach ($normalizedJobs as $nj) {
                $subCode = $jobCount > 1 ? ($jobId . '-' . $nj['job_index']) : $jobId;
                $jobIns->execute([
                    $orderId,
                    $nj['job_index'],
                    $subCode,
                    $nj['woodwork_category'],
                    $nj['width_inches'],
                    $nj['height_inches'],
                    $nj['frame_section'],
                    $nj['door_thickness'],
                    $nj['leaf_type'],
                    $nj['wood_species'],
                    $nj['carving_pattern'],
                    $nj['polish_shade'],
                    $nj['hardware'],
                    $nj['quantity'],
                    $nj['custom_notes'],
                    $nj['workshop_notes'],
                    json_encode($nj['custom_fields'], JSON_UNESCAPED_UNICODE),
                    json_encode($nj['reference_design_ids']),
                    json_encode($nj['reference_elements'], JSON_UNESCAPED_UNICODE),
                    $nj['ai_output_image_url'],
                ]);
            }

            $pdo->prepare('INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes) VALUES (?, 1, ?, ?, ?)')
                ->execute([
                    $orderId,
                    getStageName(1),
                    $authUser['id'],
                    ($isDispatched ? 'Order confirmed and dispatched to Production Workshop' : 'Order confirmed and saved')
                        . ($jobCount > 1 ? " ($jobCount jobs, Total Qty: $totalQty)" : ''),
                ]);

            $pdo->commit();

            // Auto-register any newly entered "Other" select box values into Master Settings / Categories
            $addedMasterValues = [];
            $updatedMasterSettings = null;
            try {
                $addedMasterValues = registerMasterSelectValuesFromOrderPhp(
                    $pdo,
                    $normalizedJobs,
                    $body,
                    $orderCustomFields,
                    (int)($authUser['id'] ?? 0)
                );
                if (!empty($addedMasterValues) || $createBranchIfMissing) {
                    $updatedMasterSettings = getMasterSettingsPhp($pdo, false, false);
                }
            } catch (Throwable $msErr) {
                // Order is already saved; never fail the order creation response if master sync encounters an error
            }

            $get = $pdo->prepare(
                'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                        pu.name AS assigned_production_user_name
                 FROM orders o
                 JOIN customers c ON c.id = o.customer_id
                 LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
                 WHERE o.id = ?'
            );
            $get->execute([$orderId]);
            $createdOrder = $get->fetch();
            if ($createdOrder) {
                notifyOrderCreatedPhp($pdo, $createdOrder);
                if ($isDispatched) {
                    notifyOrderAssignedPhp($pdo, $createdOrder);
                }
                syncDeliveryNotificationsPhp($pdo);
            }
            $respPayload = [
                'success' => true,
                'order' => attachOrderRelationsPhp($pdo, $createdOrder),
            ];
            if (!empty($addedMasterValues)) {
                $respPayload['added_master_values'] = $addedMasterValues;
            }
            if ($updatedMasterSettings !== null) {
                $respPayload['master_settings'] = $updatedMasterSettings;
            }
            jsonResponse($respPayload, 201);
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            jsonResponse(['success' => false, 'message' => 'Failed to create order: ' . $e->getMessage()], 500);
        }
    }

    // DELETE /api/orders/:id or POST /api/orders/:id/delete (Admin / Owner ONLY)
    if (
        ($method === 'DELETE' && $id !== null && !isset($segments[1])) ||
        ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'delete')
    ) {
        if (!in_array((string)($authUser['role'] ?? ''), ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can delete orders'], 403);
        }
        $chk = $pdo->prepare('SELECT id, job_id FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        $existing = $chk->fetch();
        if (!$existing) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }
        $pdo->prepare('DELETE FROM orders WHERE id = ?')->execute([$id]);
        jsonResponse(['success' => true, 'message' => 'Order ' . ($existing['job_id'] ?? ('#' . $id)) . ' deleted']);
    }

    // PUT or POST /api/orders/:id
    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $id !== null && !isset($segments[1])) {
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();
        $fields = [];
        $params = [];

        if (isset($body['total_cost']) || isset($body['advance_amount'])) {
            $ex = $pdo->prepare('SELECT total_cost, advance_amount FROM orders WHERE id = ?');
            $ex->execute([$id]);
            $row = $ex->fetch();
            if (!$row) jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
            $newTotal = isset($body['total_cost']) ? (float)$body['total_cost'] : (float)$row['total_cost'];
            $newAdv = isset($body['advance_amount']) ? (float)$body['advance_amount'] : (float)$row['advance_amount'];
            $fields[] = 'total_cost = ?, advance_amount = ?, balance_amount = ?';
            array_push($params, $newTotal, $newAdv, max(0, $newTotal - $newAdv));
        }
        foreach (['expected_delivery_date', 'priority', 'workshop_notes', 'custom_notes'] as $k) {
            if (array_key_exists($k, $body)) {
                $fields[] = "$k = ?";
                $params[] = $body[$k];
            }
        }
        $assignmentUpdated = false;
        if (array_key_exists('assigned_production_user_id', $body)) {
            $fields[] = 'assigned_production_user_id = ?';
            $params[] = !empty($body['assigned_production_user_id']) ? (int)$body['assigned_production_user_id'] : null;
            $assignmentUpdated = true;
        }
        if (array_key_exists('production_place', $body)) {
            $place = trim((string)($body['production_place'] ?? ''));
            $fields[] = 'production_place = ?';
            $params[] = $place !== '' ? $place : null;
        }
        if (!$fields) jsonResponse(['success' => false, 'message' => 'No fields to update'], 400);
        $params[] = $id;
        $pdo->prepare('UPDATE orders SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);

        $get = $pdo->prepare(
            'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                    pu.name AS assigned_production_user_name
             FROM orders o
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ?'
        );
        $get->execute([$id]);
        $updated = $get->fetch();
        if ($updated) {
            if ($assignmentUpdated) {
                notifyOrderAssignedPhp($pdo, $updated);
            }
            syncDeliveryNotificationsPhp($pdo);
        }
        jsonResponse(['success' => true, 'order' => attachOrderRelationsPhp($pdo, $updated)]);
    }

    jsonResponse(['success' => false, 'message' => 'Orders endpoint not found'], 404);
}

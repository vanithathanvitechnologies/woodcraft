<?php
require_once __DIR__ . '/../helpers/notifications.php';
require_once __DIR__ . '/../helpers/process_steps.php';

// STRICT PRIVACY-PROTECTED COLUMNS ONLY — ZERO Customer Name, Mobile, Address, Pricing, or Job Sheet URL!
const RESTRICTED_JOB_COLS = '
  o.id, o.job_id, o.branch_id, o.branch_name, o.woodwork_category, o.width_inches, o.height_inches,
  o.frame_section, o.door_thickness, o.leaf_type, o.wood_species,
  o.carving_pattern, o.polish_shade, o.hardware, o.quantity, o.job_count,
  o.workshop_notes, o.custom_fields_json, o.reference_design_ids, o.reference_elements,
  o.ai_output_image_url, o.expected_delivery_date, o.priority,
  o.current_stage, o.current_stage_name, o.has_blocker, o.blocker_note,
  o.production_place, o.assigned_production_user_id,
  pu.name AS assigned_production_user_name,
  o.created_at, o.updated_at
';

function enrichRestrictedJobPhp(PDO $pdo, array $job): array {
    $refIds = parseJsonField($job['reference_design_ids'] ?? null, []);
    $refDesigns = [];
    if (count($refIds) > 0) {
        $placeholders = implode(',', array_fill(0, count($refIds), '?'));
        // base_price intentionally excluded for workshop privacy
        $stmt = $pdo->prepare("SELECT id, title, category, carving_style, wood_species, image_url FROM design_catalog WHERE id IN ($placeholders)");
        $stmt->execute($refIds);
        $refDesigns = $stmt->fetchAll();
    }

    $hStmt = $pdo->prepare(
        'SELECT h.id, h.stage_number, h.stage_name, h.notes, h.is_blocker, h.created_at, u.name AS updated_by_name
         FROM order_stage_history h
         LEFT JOIN users u ON u.id = h.updated_by
         WHERE h.order_id = ?
         ORDER BY h.created_at ASC'
    );
    $hStmt->execute([$job['id']]);

    $pStmt = $pdo->prepare(
        'SELECT p.id, p.stage_number, p.stage_name, p.photo_url, p.caption, p.created_at, u.name AS uploaded_by_name
         FROM order_progress_photos p
         LEFT JOIN users u ON u.id = p.uploaded_by
         WHERE p.order_id = ?
         ORDER BY p.created_at DESC'
    );
    $pStmt->execute([$job['id']]);

    $job['reference_design_ids'] = $refIds;
    $job['reference_elements'] = parseJsonField($job['reference_elements'] ?? null, []);
    $job['reference_designs'] = $refDesigns;
    $job['custom_fields'] = function_exists('sanitizeCustomFieldEntriesPhp')
        ? sanitizeCustomFieldEntriesPhp(parseJsonField($job['custom_fields_json'] ?? null, []), true)
        : [];
    unset($job['custom_fields_json']);
    if (function_exists('getOrderJobsListPhp')) {
        $job['jobs'] = getOrderJobsListPhp($pdo, $job, true, true);
        foreach ($job['jobs'] as $idx => $ji) {
            $jiId = (int)($ji['id'] ?? 0);
            $steps = getOrderProcessStepsPhp($pdo, (int)$job['id'], true, $job, $jiId);
            $job['jobs'][$idx]['process_steps'] = $steps;
            $job['jobs'][$idx]['process_summary'] = summarizeProcessProgressPhp($steps);
        }
        $job['job_count'] = count($job['jobs']);
    }
    $job['stage_history'] = $hStmt->fetchAll();
    $job['progress_photos'] = $pStmt->fetchAll();
    $job['process_steps'] = !empty($job['jobs'][0]['process_steps'])
        ? $job['jobs'][0]['process_steps']
        : getOrderProcessStepsPhp($pdo, (int)$job['id'], true, $job);
    $job['process_summary'] = summarizeOrderAllJobsProgressPhp($pdo, (int)$job['id'], true, $job);
    $job['process_planned_count'] = $job['process_summary']['planned_count'];
    $job['red_alert_count'] = $job['process_summary']['red_alert_count'];
    $job['red_alert_steps'] = $job['process_summary']['red_alert_steps'];
    $job['due_today_count'] = $job['process_summary']['due_today_count'];
    $job['due_today_steps'] = $job['process_summary']['due_today_steps'];
    return attachAiStyleGuideMetaPhp($job);
}

function assertProductionJobAccessPhp(PDO $pdo, array $authUser, int $orderId): void {
    $role = (string)($authUser['role'] ?? '');
    if ($role !== 'production' && $role !== 'sales') {
        return;
    }
    $chk = $pdo->prepare('SELECT is_dispatched, assigned_production_user_id, sales_user_id FROM orders WHERE id = ? LIMIT 1');
    $chk->execute([$orderId]);
    $row = $chk->fetch();
    if (!$row) {
        jsonResponse(['success' => false, 'message' => 'Job not found'], 404);
    }
    if ($role === 'production') {
        if (empty($row['is_dispatched']) || (int)($row['assigned_production_user_id'] ?? 0) !== (int)$authUser['id']) {
            jsonResponse(['success' => false, 'message' => 'Access denied: this job is not assigned to you'], 403);
        }
    } elseif ($role === 'sales') {
        if ((int)($row['sales_user_id'] ?? 0) !== (int)$authUser['id']) {
            jsonResponse(['success' => false, 'message' => 'Access denied: you can only view jobs for orders created by you'], 403);
        }
    }
}

function handleProductionRoutes(string $method, array $segments): void {
    $pdo = getDb();

    // GET /api/production/team — Active production members list for order assignment
    if ($method === 'GET' && ($segments[0] ?? '') === 'team') {
        requireRoles(['admin', 'owner', 'sales', 'production']);
        $stmt = $pdo->query("SELECT id, name, phone FROM users WHERE role = 'production' AND is_active = 1 ORDER BY name ASC");
        jsonResponse(['success' => true, 'members' => $stmt->fetchAll()]);
    }

    if (($segments[0] ?? '') !== 'jobs') {
        jsonResponse(['success' => false, 'message' => 'Production endpoint not found'], 404);
    }

    // GET /api/production/jobs
    if ($method === 'GET' && !isset($segments[1])) {
        $authUser = requireRoles(['production', 'owner', 'sales', 'admin']);
        $filter = $_GET['filter'] ?? 'all';
        $search = trim((string)($_GET['search'] ?? ''));

        $sql = 'SELECT ' . RESTRICTED_JOB_COLS . ',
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
                LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
                WHERE o.is_dispatched = 1';
        $params = [];
        $role = (string)($authUser['role'] ?? '');
        if ($role === 'production') {
            $sql .= ' AND o.assigned_production_user_id = ?';
            $params[] = (int)$authUser['id'];
        } elseif ($role === 'sales') {
            $sql .= ' AND o.sales_user_id = ?';
            $params[] = (int)$authUser['id'];
        }
        if ($filter === 'new') {
            $sql .= ' AND (o.current_stage = 1 OR (o.current_stage < 8 AND o.current_stage_name = "Planning Scheduled"))';
        } elseif ($filter === 'in_progress') {
            $sql .= ' AND o.current_stage > 1 AND o.current_stage < 8 AND COALESCE(o.current_stage_name, "") != "Planning Scheduled"';
        } elseif ($filter === 'completed') {
            $sql .= ' AND o.current_stage = 8';
        }

        if ($search !== '') {
            $sql .= ' AND (o.job_id LIKE ? OR o.woodwork_category LIKE ? OR o.wood_species LIKE ? OR o.carving_pattern LIKE ? OR o.production_place LIKE ?)';
            $like = "%$search%";
            array_push($params, $like, $like, $like, $like, $like);
        }

        $sql .= ' ORDER BY FIELD(o.priority, "Urgent", "High", "Normal"), o.expected_delivery_date ASC';
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();

        syncDeliveryNotificationsPhp($pdo);
        $orderIds = array_column($rows, 'id');
        $alertMap = getOrderRedAlertMapPhp($pdo, $orderIds);
        $jobsMap = function_exists('getOrderJobsMapPhp') ? getOrderJobsMapPhp($pdo, $orderIds, true) : [];
        $jobProgMap = function_exists('getOrderJobsProgressSummaryMapPhp') ? getOrderJobsProgressSummaryMapPhp($pdo, $orderIds) : [];
        $trackablePerJob = count(TRACKABLE_PROCESS_STEPS);

        $today = date('Y-m-d');
        $filtered = [];
        foreach ($rows as $r) {
            $r['reference_design_ids'] = parseJsonField($r['reference_design_ids'] ?? null, []);
            $r['reference_elements'] = parseJsonField($r['reference_elements'] ?? null, []);
            $r['custom_fields'] = function_exists('sanitizeCustomFieldEntriesPhp')
                ? sanitizeCustomFieldEntriesPhp(parseJsonField($r['custom_fields_json'] ?? null, []), true)
                : [];
            unset($r['custom_fields_json']);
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
                    'workshop_notes' => (string)($r['workshop_notes'] ?? ''),
                    'custom_fields' => $r['custom_fields'],
                    'ai_output_image_url' => (string)($r['ai_output_image_url'] ?? ''),
                ]];
            }
            $r['job_count'] = count($r['jobs']);
            $jobCountForOrder = $r['job_count'];
            $firstStepKey = array_key_first(TRACKABLE_PROCESS_STEPS);
            $defaultFirstStep = '#' . $firstStepKey . ' ' . TRACKABLE_PROCESS_STEPS[$firstStepKey];
            foreach ($r['jobs'] as $jIdx => &$ji) {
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
            $daysLeft = (int)($r['days_left'] ?? 0);
            $r['is_delivery_reached'] = ($stageNum < 8 && $r['expected_delivery_date'] <= $today);
            $r['is_due_soon'] = ($stageNum < 8 && $r['expected_delivery_date'] > $today && $daysLeft <= 2);
            $r['process_total_steps'] = max(1, (int)$r['job_count']) * count(TRACKABLE_PROCESS_STEPS);

            $am = $alertMap[(int)$r['id']] ?? null;
            $r['process_planned_count'] = $am ? $am['process_planned_count'] : 0;
            $r['red_alert_count'] = $am ? $am['red_alert_count'] : 0;
            $r['red_alert_steps'] = $am ? $am['red_alert_steps'] : [];
            $r['due_today_count'] = $am ? $am['due_today_count'] : 0;
            $r['due_today_steps'] = $am ? $am['due_today_steps'] : [];

            if ($filter === 'red_alert' && $r['red_alert_count'] <= 0) {
                continue;
            }
            $filtered[] = $r;
        }
        jsonResponse(['success' => true, 'stages' => PRODUCTION_STAGES, 'jobs' => $filtered]);
    }

    // GET /api/production/jobs/by-job-id/:jobId
    if ($method === 'GET' && ($segments[1] ?? '') === 'by-job-id' && !empty($segments[2])) {
        $authUser = requireRoles(['production', 'owner', 'sales', 'admin']);
        $role = (string)($authUser['role'] ?? '');
        $sql = 'SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.job_id = ?';
        $params = [trim($segments[2])];
        if ($role === 'production') {
            $sql .= ' AND o.is_dispatched = 1 AND o.assigned_production_user_id = ?';
            $params[] = (int)$authUser['id'];
        } elseif ($role === 'sales') {
            $sql .= ' AND o.sales_user_id = ?';
            $params[] = (int)$authUser['id'];
        }
        $sql .= ' LIMIT 1';
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $job = $stmt->fetch();
        if (!$job) jsonResponse(['success' => false, 'message' => 'Job ID not found'], 404);
        jsonResponse(['success' => true, 'job' => enrichRestrictedJobPhp($pdo, $job)]);
    }

    $id = isset($segments[1]) && is_numeric($segments[1]) ? (int)$segments[1] : null;

    // GET /api/production/jobs/:id
    if ($method === 'GET' && $id !== null && !isset($segments[2])) {
        $authUser = requireRoles(['production', 'owner', 'sales', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        $stmt = $pdo->prepare('SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ? LIMIT 1');
        $stmt->execute([$id]);
        $job = $stmt->fetch();
        if (!$job) jsonResponse(['success' => false, 'message' => 'Job not found'], 404);
        jsonResponse(['success' => true, 'job' => enrichRestrictedJobPhp($pdo, $job), 'stages' => PRODUCTION_STAGES]);
    }

    // PATCH /api/production/jobs/:id/assign
    if (($method === 'PATCH' || $method === 'POST') && $id !== null && ($segments[2] ?? '') === 'assign') {
        $authUser = requireRoles(['owner', 'admin', 'sales']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();
        $fields = [];
        $params = [];
        $assignedUpdated = false;
        if (array_key_exists('assigned_production_user_id', $body)) {
            $fields[] = 'assigned_production_user_id = ?';
            $params[] = !empty($body['assigned_production_user_id']) ? (int)$body['assigned_production_user_id'] : null;
            $assignedUpdated = true;
        }
        if (array_key_exists('production_place', $body)) {
            $place = trim((string)($body['production_place'] ?? ''));
            $fields[] = 'production_place = ?';
            $params[] = $place !== '' ? $place : null;
        }
        if (!$fields) jsonResponse(['success' => false, 'message' => 'Nothing to update'], 400);

        $params[] = $id;
        $pdo->prepare('UPDATE orders SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);

        $stmt = $pdo->prepare('SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ?');
        $stmt->execute([$id]);
        $job = $stmt->fetch();
        if (!$job) jsonResponse(['success' => false, 'message' => 'Job not found'], 404);

        if ($assignedUpdated) {
            notifyOrderAssignedPhp($pdo, $job);
        }
        syncDeliveryNotificationsPhp($pdo);
        jsonResponse(['success' => true, 'message' => 'Production assignment saved', 'job' => enrichRestrictedJobPhp($pdo, $job)]);
    }

    // PATCH /api/production/jobs/:id/stage
    if (($method === 'PATCH' || $method === 'POST') && $id !== null && ($segments[2] ?? '') === 'stage') {
        $authUser = requireRoles(['production', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();
        $stageNum = (int)($body['stage_number'] ?? 0);
        $notes = (string)($body['notes'] ?? '');
        $clearBlocker = !array_key_exists('clear_blocker', $body) || $body['clear_blocker'] !== false;

        if ($stageNum < 1 || $stageNum > 8) {
            jsonResponse(['success' => false, 'message' => 'Valid stage_number (1 to 8) is required'], 400);
        }

        $stageName = getStageName($stageNum);
        $pdo->prepare(
            'UPDATE orders
             SET current_stage = ?,
                 current_stage_name = ?,
                 assigned_production_user_id = COALESCE(assigned_production_user_id, ?),
                 has_blocker = CASE WHEN ? THEN 0 ELSE has_blocker END,
                 blocker_note = CASE WHEN ? THEN NULL ELSE blocker_note END
             WHERE id = ?'
        )->execute([$stageNum, $stageName, $authUser['id'], $clearBlocker ? 1 : 0, $clearBlocker ? 1 : 0, $id]);

        $pdo->prepare(
            'INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker) VALUES (?, ?, ?, ?, ?, 0)'
        )->execute([$id, $stageNum, $stageName, $authUser['id'], $notes ?: "Moved to $stageName"]);

        notifyProductionStageUpdatePhp($pdo, $id, $stageNum, $stageName, $notes, (string)($authUser['name'] ?? ''));
        syncDeliveryNotificationsPhp($pdo);

        $stmt = $pdo->prepare('SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ?');
        $stmt->execute([$id]);
        jsonResponse(['success' => true, 'job' => enrichRestrictedJobPhp($pdo, $stmt->fetch())]);
    }

    // PATCH /api/production/jobs/:orderId/items/:jobItemId/status
    if (
        $method === 'PATCH' &&
        $id !== null &&
        ($segments[2] ?? '') === 'items' &&
        is_numeric($segments[3] ?? null) &&
        ($segments[4] ?? '') === 'status'
    ) {
        $authUser = requireRoles(['production', 'owner', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);

        $jobItemId = (int)$segments[3];
        $body = getJsonBody();
        $status = strtolower(trim((string)($body['status'] ?? '')));
        if (!in_array($status, ['pending', 'completed'], true)) {
            jsonResponse(['success' => false, 'message' => 'Invalid status (use pending or completed)'], 400);
        }

        if ($jobItemId <= 0) {
            $existingStmt = $pdo->prepare('SELECT id FROM order_jobs WHERE order_id = ? LIMIT 1');
            $existingStmt->execute([$id]);
            if ($existingStmt->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Order job not found'], 404);
            }

            $legacyStmt = $pdo->prepare(
                'SELECT id, job_id, woodwork_category, width_inches, height_inches, frame_section,
                        door_thickness, leaf_type, wood_species, carving_pattern, polish_shade,
                        hardware, quantity, custom_notes, workshop_notes, custom_fields_json,
                        reference_design_ids, reference_elements, ai_output_image_url
                 FROM orders WHERE id = ? LIMIT 1'
            );
            $legacyStmt->execute([$id]);
            $legacyOrder = $legacyStmt->fetch();
            if (!$legacyOrder) {
                jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
            }

            $pdo->prepare(
                'INSERT INTO order_jobs (
                    order_id, job_index, job_code, woodwork_category, width_inches, height_inches,
                    frame_section, door_thickness, leaf_type, wood_species, carving_pattern,
                    polish_shade, hardware, quantity, job_status, custom_notes, workshop_notes,
                    custom_fields_json, reference_design_ids, reference_elements, ai_output_image_url
                 ) VALUES (?, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
            )->execute([
                (int)$legacyOrder['id'],
                (string)$legacyOrder['job_id'],
                (string)$legacyOrder['woodwork_category'],
                $legacyOrder['width_inches'],
                $legacyOrder['height_inches'],
                (string)$legacyOrder['frame_section'],
                (string)$legacyOrder['door_thickness'],
                (string)$legacyOrder['leaf_type'],
                (string)$legacyOrder['wood_species'],
                $legacyOrder['carving_pattern'],
                (string)$legacyOrder['polish_shade'],
                $legacyOrder['hardware'],
                (int)$legacyOrder['quantity'],
                $status,
                $legacyOrder['custom_notes'],
                $legacyOrder['workshop_notes'],
                $legacyOrder['custom_fields_json'],
                $legacyOrder['reference_design_ids'],
                $legacyOrder['reference_elements'],
                $legacyOrder['ai_output_image_url'],
            ]);
            $jobItemId = (int)$pdo->lastInsertId();
        } else {
            $jobStmt = $pdo->prepare(
                'SELECT id FROM order_jobs WHERE id = ? AND order_id = ? LIMIT 1'
            );
            $jobStmt->execute([$jobItemId, $id]);
            if (!$jobStmt->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Order job not found'], 404);
            }
        }

        $pdo->prepare(
            'UPDATE order_jobs SET job_status = ? WHERE id = ? AND order_id = ?'
        )->execute([$status, $jobItemId, $id]);
        $updatedStmt = $pdo->prepare(
            'SELECT id, order_id, job_index, job_code, job_status FROM order_jobs WHERE id = ? LIMIT 1'
        );
        $updatedStmt->execute([$jobItemId]);
        jsonResponse([
            'success' => true,
            'message' => 'Job status updated',
            'job' => $updatedStmt->fetch(),
        ]);
    }

    // PATCH or POST /api/production/jobs/:id/process — Update Planning Date, Actual Date, or Revert to Pending (per job_item_id)
    if (($method === 'PATCH' || $method === 'POST') && $id !== null && ($segments[2] ?? '') === 'process') {
        $authUser = requireRoles(['production', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();

        $stepsInput = [];
        if (!empty($body['steps']) && is_array($body['steps'])) {
            $stepsInput = $body['steps'];
        } else {
            $stepsInput = [$body];
        }

        $defaultJobItemId = (int)($body['job_item_id'] ?? 0);
        $summary = null;
        $notifiedSteps = [];
        try {
            foreach ($stepsInput as $item) {
                if (!is_array($item)) continue;
                $sNo = (int)($item['s_no'] ?? 0);
                if ($sNo < 6 || $sNo > 36) {
                    jsonResponse(['success' => false, 'message' => 'Rows 1 to 5 are auto-filled. Select process row 6 to 36.'], 400);
                }
                $jobItemId = isset($item['job_item_id']) ? (int)$item['job_item_id'] : $defaultJobItemId;
                $hasPlan = array_key_exists('planning_date', $item);
                $hasActual = array_key_exists('actual_date', $item);
                $planDate = $hasPlan ? (string)($item['planning_date'] ?? '') : null;
                $actualDate = $hasActual ? (string)($item['actual_date'] ?? '') : null;
                if (!$hasActual && array_key_exists('mark_done', $item)) {
                    $hasActual = true;
                    $actualDate = !empty($item['mark_done']) ? date('d.m.y') : '';
                }
                $revertToPending = !empty($item['revert_to_pending']);
                $revertReason = array_key_exists('revert_reason', $item)
                    ? trim((string)($item['revert_reason'] ?? ''))
                    : (array_key_exists('reason', $item) ? trim((string)($item['reason'] ?? '')) : null);
                $notes = array_key_exists('notes', $item) ? (string)($item['notes'] ?? '') : null;
                $summary = updateOrderProcessStepPhp(
                    $pdo,
                    $id,
                    $sNo,
                    $planDate,
                    $actualDate,
                    (int)$authUser['id'],
                    $notes,
                    $hasPlan,
                    $hasActual,
                    $jobItemId,
                    $revertToPending,
                    $revertReason
                );
                $isMarkedDone = ($hasActual && trim((string)$actualDate) !== '' && trim((string)$actualDate) !== '-' && !$revertToPending);
                if ($revertToPending || $isMarkedDone) {
                    $notifiedSteps[] = [
                        's_no' => $sNo,
                        'reverted' => $revertToPending,
                        'done' => $isMarkedDone,
                        'reason' => (string)($revertReason ?? ''),
                    ];
                }
            }
        } catch (InvalidArgumentException $ie) {
            jsonResponse(['success' => false, 'message' => $ie->getMessage()], 400);
        }

        foreach ($notifiedSteps as $ns) {
            notifyProcessStepActionPhp(
                $pdo,
                $id,
                (int)$ns['s_no'],
                !empty($ns['reverted']),
                !empty($ns['done']),
                (string)$ns['reason'],
                (string)($authUser['name'] ?? '')
            );
        }
        syncDeliveryNotificationsPhp($pdo);

        $stmt = $pdo->prepare('SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ?');
        $stmt->execute([$id]);
        $jobRow = $stmt->fetch();
        if (!$jobRow) jsonResponse(['success' => false, 'message' => 'Job not found'], 404);
        jsonResponse(['success' => true, 'summary' => $summary, 'job' => enrichRestrictedJobPhp($pdo, $jobRow)]);
    }

    // POST /api/production/jobs/:id/blocker
    if ($method === 'POST' && $id !== null && ($segments[2] ?? '') === 'blocker') {
        $authUser = requireRoles(['production', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        $body = getJsonBody();
        $resolved = !empty($body['resolved']);
        $note = trim((string)($body['blocker_note'] ?? ''));

        $ex = $pdo->prepare('SELECT current_stage, current_stage_name FROM orders WHERE id = ?');
        $ex->execute([$id]);
        $row = $ex->fetch();
        if (!$row) jsonResponse(['success' => false, 'message' => 'Job not found'], 404);

        if ($resolved) {
            $pdo->prepare('UPDATE orders SET has_blocker = 0, blocker_note = NULL WHERE id = ?')->execute([$id]);
            $pdo->prepare('INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker) VALUES (?, ?, ?, ?, ?, 0)')
                ->execute([$id, $row['current_stage'], $row['current_stage_name'], $authUser['id'], 'Blocker resolved by workshop']);
        } else {
            if (!$note) jsonResponse(['success' => false, 'message' => 'Please describe the workshop issue/blocker'], 400);
            $pdo->prepare('UPDATE orders SET has_blocker = 1, blocker_note = ? WHERE id = ?')->execute([$note, $id]);
            $pdo->prepare('INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker) VALUES (?, ?, ?, ?, ?, 1)')
                ->execute([$id, $row['current_stage'], $row['current_stage_name'], $authUser['id'], "HOLD / BLOCKER: $note"]);
        }

        notifyProductionBlockerPhp($pdo, $id, $resolved, $note, (string)($authUser['name'] ?? ''));

        $stmt = $pdo->prepare('SELECT ' . RESTRICTED_JOB_COLS . ' FROM orders o LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE o.id = ?');
        $stmt->execute([$id]);
        jsonResponse(['success' => true, 'job' => enrichRestrictedJobPhp($pdo, $stmt->fetch())]);
    }

    // POST /api/production/jobs/:id/photos
    if ($method === 'POST' && $id !== null && ($segments[2] ?? '') === 'photos') {
        $authUser = requireRoles(['production', 'admin']);
        assertProductionJobAccessPhp($pdo, $authUser, $id);
        if (empty($_FILES['photo']) || $_FILES['photo']['error'] !== UPLOAD_ERR_OK) {
            jsonResponse(['success' => false, 'message' => 'Photo file is required'], 400);
        }

        $ex = $pdo->prepare('SELECT current_stage, current_stage_name FROM orders WHERE id = ?');
        $ex->execute([$id]);
        $row = $ex->fetch();
        if (!$row) jsonResponse(['success' => false, 'message' => 'Job not found'], 404);

        $targetDir = __DIR__ . '/../uploads/progress';
        if (!is_dir($targetDir)) mkdir($targetDir, 0755, true);

        $ext = pathinfo($_FILES['photo']['name'], PATHINFO_EXTENSION) ?: 'jpg';
        $fname = 'progress-' . time() . '-' . random_int(1000, 9999) . '.' . $ext;
        move_uploaded_file($_FILES['photo']['tmp_name'], "$targetDir/$fname");
        $photoUrl = "/uploads/progress/$fname";

        $stageNum = !empty($_POST['stage_number']) ? (int)$_POST['stage_number'] : (int)$row['current_stage'];
        $stageName = getStageName($stageNum);
        $caption = $_POST['caption'] ?? "Progress photo at $stageName";

        $ins = $pdo->prepare('INSERT INTO order_progress_photos (order_id, stage_number, stage_name, photo_url, caption, uploaded_by) VALUES (?, ?, ?, ?, ?, ?)');
        $ins->execute([$id, $stageNum, $stageName, $photoUrl, $caption, $authUser['id']]);
        $photoId = (int)$pdo->lastInsertId();

        notifyProgressPhotoUploadedPhp($pdo, $id, $stageName, (string)$caption);

        $get = $pdo->prepare('SELECT * FROM order_progress_photos WHERE id = ?');
        $get->execute([$photoId]);
        jsonResponse(['success' => true, 'photo' => $get->fetch()], 201);
    }

    jsonResponse(['success' => false, 'message' => 'Production endpoint not found'], 404);
}

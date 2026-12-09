<?php
require_once __DIR__ . '/../helpers/notifications.php';
require_once __DIR__ . '/../helpers/process_steps.php';
require_once __DIR__ . '/pricing.php';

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
    $order['stage_history'] = $hStmt->fetchAll();
    $order['progress_photos'] = $pStmt->fetchAll();
    $order['process_steps'] = getOrderProcessStepsPhp($pdo, (int)$order['id'], false, $order);
    $order['process_summary'] = summarizeProcessProgressPhp($order['process_steps']);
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
    $authUser = requireRoles(['admin', 'owner', 'sales']);
    $isSales = ((string)($authUser['role'] ?? '') === 'sales');
    $authUserId = (int)$authUser['id'];
    $pdo = getDb();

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

    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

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

    // POST / PUT / PATCH /api/orders/:id/process-schedule — Sales/Admin sets dates & notification preferences for processes 6..36
    if (in_array($method, ['POST', 'PUT', 'PATCH'], true) && $id !== null && ($segments[1] ?? '') === 'process-schedule') {
        if (!in_array((string)($authUser['role'] ?? ''), ['sales', 'admin'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Sales Team or Admin can set process dates & notifications'], 403);
        }
        assertSalesOrderAccessPhp($pdo, $authUser, $id);
        $chk = $pdo->prepare('SELECT id FROM orders WHERE id = ? LIMIT 1');
        $chk->execute([$id]);
        if (!$chk->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Order not found'], 404);
        }

        $body = getJsonBody();
        $stepsInput = [];
        if (!empty($body['steps']) && is_array($body['steps'])) {
            $stepsInput = $body['steps'];
        } elseif (!empty($body['s_no'])) {
            $stepsInput = [$body];
        } else {
            jsonResponse(['success' => false, 'message' => 'steps array is required'], 400);
        }

        try {
            $summary = saveOrderProcessSchedulePhp($pdo, $id, $stepsInput, (int)$authUser['id']);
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
            $sql .= ' AND (o.job_id LIKE ? OR c.name LIKE ? OR c.mobile LIKE ? OR o.woodwork_category LIKE ? OR o.wood_species LIKE ? OR o.production_place LIKE ? OR pu.name LIKE ?)';
            $like = '%' . trim($_GET['search']) . '%';
            array_push($params, $like, $like, $like, $like, $like, $like, $like);
        }
        if (!empty($_GET['stage']) && $_GET['stage'] !== 'all') {
            $sql .= ' AND o.current_stage = ?';
            $params[] = (int)$_GET['stage'];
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
        $alertMap = getOrderRedAlertMapPhp($pdo, array_column($rows, 'id'));
        $redAlertOnly = ($_GET['red_alert_only'] ?? '') === 'true';

        $today = date('Y-m-d');
        $filtered = [];
        foreach ($rows as $r) {
            $r['reference_design_ids'] = parseJsonField($r['reference_design_ids'] ?? null, []);
            $r['reference_elements'] = parseJsonField($r['reference_elements'] ?? null, []);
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
        $pdo->beginTransaction();
        try {
            $customerId = $body['customer_id'] ?? null;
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
            }

            $year = date('Y');
            $cntStmt = $pdo->prepare("SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(job_id, '-', -1) AS UNSIGNED)), 0) AS max_num FROM orders WHERE job_id LIKE ?");
            $cntStmt->execute(["SUW-$year-%"]);
            $nextNum = ((int)($cntStmt->fetch()['max_num'] ?? 0)) + 1;
            $jobId = sprintf('SUW-%s-%04d', $year, $nextNum);

            $total = (float)($body['total_cost'] ?? 0);
            $advance = (float)($body['advance_amount'] ?? 0);
            $balance = max(0, $total - $advance);
            $delivery = $body['expected_delivery_date'] ?? date('Y-m-d', strtotime('+14 days'));
            $isDispatched = array_key_exists('is_dispatched', $body) ? ($body['is_dispatched'] ? 1 : 0) : 1;

            $ins = $pdo->prepare(
                'INSERT INTO orders (
                  job_id, customer_id, sales_user_id,
                  woodwork_category, width_inches, height_inches, frame_section, door_thickness,
                  leaf_type, wood_species, carving_pattern, polish_shade, hardware, quantity,
                  custom_notes, workshop_notes, reference_design_ids, reference_elements, ai_output_image_url,
                  total_cost, advance_amount, balance_amount,
                  expected_delivery_date, priority, current_stage, current_stage_name, is_dispatched,
                  assigned_production_user_id, production_place
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?, ?)'
            );
            $ins->execute([
                $jobId,
                $customerId,
                $authUser['id'],
                $body['woodwork_category'] ?? 'Door',
                (float)($body['width_inches'] ?? 36),
                (float)($body['height_inches'] ?? 84),
                $body['frame_section'] ?? '5 x 3 inch',
                $body['door_thickness'] ?? '1.75 inch (45mm)',
                $body['leaf_type'] ?? 'Single Leaf',
                $body['wood_species'] ?? 'Burma Teak',
                $body['carving_pattern'] ?? 'Royal Lotus & Pillar',
                $body['polish_shade'] ?? 'Natural Teak Matte',
                $body['hardware'] ?? 'Antique Brass Handle & Mortise Lock',
                max(1, (int)($body['quantity'] ?? 1)),
                $body['custom_notes'] ?? '',
                $body['workshop_notes'] ?? ($body['custom_notes'] ?? ''),
                json_encode($body['reference_design_ids'] ?? []),
                json_encode($body['reference_elements'] ?? []),
                $body['ai_output_image_url'] ?? '',
                $total,
                $advance,
                $balance,
                $delivery,
                $body['priority'] ?? 'Normal',
                getStageName(1),
                $isDispatched,
                !empty($body['assigned_production_user_id']) ? (int)$body['assigned_production_user_id'] : null,
                trim((string)($body['production_place'] ?? '')) !== '' ? trim((string)$body['production_place']) : null,
            ]);
            $orderId = (int)$pdo->lastInsertId();

            $pdo->prepare('INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes) VALUES (?, 1, ?, ?, ?)')
                ->execute([
                    $orderId,
                    getStageName(1),
                    $authUser['id'],
                    $isDispatched ? 'Order confirmed and dispatched to Production Workshop' : 'Order confirmed and saved',
                ]);

            $pdo->commit();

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
                if ($isDispatched) {
                    notifyOrderAssignedPhp($pdo, $createdOrder);
                }
                syncDeliveryNotificationsPhp($pdo);
            }
            jsonResponse(['success' => true, 'order' => attachOrderRelationsPhp($pdo, $createdOrder)], 201);
        } catch (Throwable $e) {
            if ($pdo->inTransaction()) $pdo->rollBack();
            jsonResponse(['success' => false, 'message' => 'Failed to create order: ' . $e->getMessage()], 500);
        }
    }

    // PUT /api/orders/:id
    if ($method === 'PUT' && $id !== null && !isset($segments[1])) {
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

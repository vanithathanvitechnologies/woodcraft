<?php
require_once __DIR__ . '/process_steps.php';
require_once __DIR__ . '/fcm.php';

function insertNotificationWithPushPhp(
    PDO $pdo,
    PDOStatement $ins,
    int $userId,
    int $orderId,
    ?int $processSno,
    string $type,
    string $title,
    string $message,
    ?string $notifyForDate
): void {
    $ins->execute([$userId, $orderId, $processSno, $type, $title, $message, $notifyForDate]);
    if ($ins->rowCount() > 0) {
        $isUrgent = (strpos($type, 'process_red_alert:') === 0)
            || ($type === 'delivery_reached')
            || ($type === 'workshop_blocker');
        $channelId = $isUrgent ? 'woodcraft_red_alerts' : 'woodcraft_alerts';
        fcmSendToUserPhp(
            $pdo,
            $userId,
            $title,
            $message,
            [
                'order_id' => (string)$orderId,
                'type' => $type,
                'process_s_no' => $processSno !== null ? (string)$processSno : '',
            ],
            $channelId
        );
    }
}

function resolveProductionRecipientsPhp(array $orderRow, array $prodUsers, array $activeProdSet): array {
    if (empty($orderRow['is_dispatched'])) {
        return [];
    }
    $assignedProdId = !empty($orderRow['assigned_production_user_id']) ? (int)$orderRow['assigned_production_user_id'] : null;
    if ($assignedProdId !== null && isset($activeProdSet[$assignedProdId])) {
        return [$assignedProdId];
    }
    return array_map('intval', $prodUsers);
}

function getOrderScheduledNotificationsPhp(PDO $pdo, int $orderId): array {
    ensureAppSchemaPhp($pdo);
    $stmt = $pdo->prepare(
        'SELECT sn.*, u.name AS created_by_name
         FROM order_scheduled_notifications sn
         LEFT JOIN users u ON u.id = sn.created_by
         WHERE sn.order_id = ?
         ORDER BY sn.notify_date ASC, sn.id DESC'
    );
    $stmt->execute([$orderId]);
    return $stmt->fetchAll();
}

function syncProcessAndScheduledNotificationsPhp(PDO $pdo): void {
    ensureAppSchemaPhp($pdo);
    backfillProcessPlannedDatesIsoPhp($pdo);

    $today = date('Y-m-d');
    $currentHour = (int)date('H');

    // 1. Auto-mark unread process notifications as read once that process step is marked Done
    try {
        $pdo->exec(
            "UPDATE notifications n
             JOIN order_process_steps s
               ON s.order_id = n.order_id
              AND (
                    n.process_s_no = s.s_no
                    OR n.type = CONCAT('process_red_alert:', s.s_no)
                    OR n.type = CONCAT('process_due:', s.s_no)
                  )
             SET n.is_read = 1
             WHERE n.is_read = 0
               AND s.s_no >= 6
               AND s.actual_date IS NOT NULL
               AND TRIM(s.actual_date) != ''
               AND TRIM(s.actual_date) != '-'"
        );
    } catch (Throwable $e) {
        // Ignore
    }

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $salesUsers = $pdo->query("SELECT id FROM users WHERE role = 'sales' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $prodUsers = $pdo->query("SELECT id FROM users WHERE role = 'production' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $activeProdSet = array_flip(array_map('intval', $prodUsers));

    $ins = $pdo->prepare(
        'INSERT IGNORE INTO notifications (user_id, order_id, process_s_no, type, title, message, notify_for_date)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );

    // 2. Scheduled Process Date Notifications (Sales enabled notification for process date -> Production Team & Owner App)
    $procDueStmt = $pdo->prepare(
        "SELECT s.order_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                s.notify_production, s.notify_owner, s.notify_message,
                o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                o.assigned_production_user_id, o.is_dispatched,
                c.name AS customer_name,
                pu.name AS assigned_production_user_name
         FROM order_process_steps s
         JOIN orders o ON o.id = s.order_id
         JOIN customers c ON c.id = o.customer_id
         LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
         WHERE s.s_no >= 6
           AND s.notify_enabled = 1
           AND s.planned_date_iso IS NOT NULL
           AND s.planned_date_iso <= ?
           AND (s.actual_date IS NULL OR TRIM(s.actual_date) = '' OR TRIM(s.actual_date) = '-')"
    );
    $procDueStmt->execute([$today]);
    $dueSteps = $procDueStmt->fetchAll();

    foreach ($dueSteps as $row) {
        $orderId = (int)$row['order_id'];
        $sNo = (int)$row['s_no'];
        $plannedIso = (string)$row['planned_date_iso'];
        $plannedDisplay = formatProcessShortDatePhp($plannedIso);
        $place = trim((string)($row['production_place'] ?? ''));
        $assignedName = trim((string)($row['assigned_production_user_name'] ?? ''));
        $customNote = trim((string)($row['notify_message'] ?? ''));

        $placeSuffix = $place !== '' ? " • Place: $place" : '';
        $assignedSuffix = $assignedName !== '' ? " • Assigned: $assignedName" : '';
        $noteSuffix = $customNote !== '' ? " • Note: $customNote" : '';
        $type = "process_due:$sNo";

        if (!empty($row['notify_owner'])) {
            $ownerTitle = "Process Scheduled ($plannedDisplay): {$sNo}. {$row['process_name']} ({$row['job_id']})";
            $ownerMsg = "{$row['customer_name']} • {$row['woodwork_category']} ({$row['wood_species']}) — Process \"{$row['process_name']}\" is scheduled for $plannedDisplay (complete before 9:00 PM).{$noteSuffix}{$assignedSuffix}{$placeSuffix}";
            foreach ($owners as $ownerId) {
                insertNotificationWithPushPhp($pdo, $ins, (int)$ownerId, $orderId, $sNo, $type, $ownerTitle, $ownerMsg, $plannedIso);
            }
        }

        if (!empty($row['notify_production'])) {
            $prodTitle = "Scheduled Process ($plannedDisplay): {$sNo}. {$row['process_name']} ({$row['job_id']})";
            // STRICT PRIVACY: Never include customer name, mobile, address, or pricing for production team
            $prodMsg = "{$row['woodwork_category']} ({$row['wood_species']}) — Process \"{$row['process_name']}\" is due on $plannedDisplay. Please complete & mark Done before 9:00 PM.{$noteSuffix}{$placeSuffix}";
            foreach (resolveProductionRecipientsPhp($row, $prodUsers, $activeProdSet) as $pid) {
                insertNotificationWithPushPhp($pdo, $ins, $pid, $orderId, $sNo, $type, $prodTitle, $prodMsg, $plannedIso);
            }
        }
    }

    // 3. Custom Scheduled Notifications created by Sales (sent on notify_date to Production Team & Owner App)
    try {
        $customStmt = $pdo->prepare(
            "SELECT sn.*, o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                    o.assigned_production_user_id, o.is_dispatched,
                    c.name AS customer_name,
                    pu.name AS assigned_production_user_name
             FROM order_scheduled_notifications sn
             JOIN orders o ON o.id = sn.order_id
             JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE sn.is_sent = 0
               AND sn.notify_date <= ?"
        );
        $customStmt->execute([$today]);
        $dueCustom = $customStmt->fetchAll();

        $markSent = $pdo->prepare('UPDATE order_scheduled_notifications SET is_sent = 1, sent_at = ? WHERE id = ?');
        $nowStr = date('Y-m-d H:i:s');

        foreach ($dueCustom as $cn) {
            $schedId = (int)$cn['id'];
            $orderId = (int)$cn['order_id'];
            $sNo = !empty($cn['process_s_no']) ? (int)$cn['process_s_no'] : null;
            $notifyDate = (string)$cn['notify_date'];
            $type = "custom_reminder:$schedId";

            $place = trim((string)($cn['production_place'] ?? ''));
            $assignedName = trim((string)($cn['assigned_production_user_name'] ?? ''));
            $placeSuffix = $place !== '' ? " • Place: $place" : '';
            $assignedSuffix = $assignedName !== '' ? " • Assigned: $assignedName" : '';
            $procPrefix = !empty($cn['process_name']) ? "Process: {$cn['process_name']} • " : '';

            $rawTitle = trim((string)$cn['title']);
            $title = $rawTitle !== '' ? "$rawTitle ({$cn['job_id']})" : "Scheduled Reminder: {$cn['job_id']}";
            $rawBody = trim((string)$cn['message']);

            if (!empty($cn['send_to_owner'])) {
                $ownerMsg = "{$cn['customer_name']} • {$procPrefix}{$rawBody}{$assignedSuffix}{$placeSuffix}";
                foreach ($owners as $ownerId) {
                    insertNotificationWithPushPhp($pdo, $ins, (int)$ownerId, $orderId, $sNo, $type, $title, $ownerMsg, $notifyDate);
                }
            }

            if (!empty($cn['send_to_production'])) {
                // STRICT PRIVACY: No customer info for production
                $prodMsg = "{$cn['woodwork_category']} ({$cn['wood_species']}) • {$procPrefix}{$rawBody}{$placeSuffix}";
                foreach (resolveProductionRecipientsPhp($cn, $prodUsers, $activeProdSet) as $pid) {
                    insertNotificationWithPushPhp($pdo, $ins, $pid, $orderId, $sNo, $type, $title, $prodMsg, $notifyDate);
                }
            }

            $markSent->execute([$nowStr, $schedId]);
        }
    } catch (Throwable $e) {
        // Ignore if table not initialized
    }

    // 4. 9:00 PM RED ALERT Notifications: Any process with a set date not marked Done by 9:00 PM IST
    // Fires at >= 21:00 on the planned date, and continues every day until Production marks the process Done!
    if ($currentHour >= PROCESS_DEADLINE_HOUR) {
        $redSql = "SELECT s.order_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                          o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                          o.assigned_production_user_id, o.is_dispatched,
                          c.name AS customer_name,
                          pu.name AS assigned_production_user_name
                   FROM order_process_steps s
                   JOIN orders o ON o.id = s.order_id
                   JOIN customers c ON c.id = o.customer_id
                   LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
                   WHERE s.s_no >= 6
                     AND s.planned_date_iso IS NOT NULL
                     AND s.planned_date_iso <= ?
                     AND (s.actual_date IS NULL OR TRIM(s.actual_date) = '' OR TRIM(s.actual_date) = '-')";
    } else {
        $redSql = "SELECT s.order_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                          o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                          o.assigned_production_user_id, o.is_dispatched,
                          c.name AS customer_name,
                          pu.name AS assigned_production_user_name
                   FROM order_process_steps s
                   JOIN orders o ON o.id = s.order_id
                   JOIN customers c ON c.id = o.customer_id
                   LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
                   WHERE s.s_no >= 6
                     AND s.planned_date_iso IS NOT NULL
                     AND s.planned_date_iso < ?
                     AND (s.actual_date IS NULL OR TRIM(s.actual_date) = '' OR TRIM(s.actual_date) = '-')";
    }

    $redStmt = $pdo->prepare($redSql);
    $redStmt->execute([$today]);
    $overdueSteps = $redStmt->fetchAll();

    foreach ($overdueSteps as $row) {
        $orderId = (int)$row['order_id'];
        $sNo = (int)$row['s_no'];
        $plannedIso = (string)$row['planned_date_iso'];
        $plannedDisplay = formatProcessShortDatePhp($plannedIso);
        $place = trim((string)($row['production_place'] ?? ''));
        $assignedName = trim((string)($row['assigned_production_user_name'] ?? ''));
        $placeSuffix = $place !== '' ? " • Place: $place" : '';
        $assignedSuffix = $assignedName !== '' ? " • Assigned: $assignedName" : '';

        if ($plannedIso === $today) {
            $delayPhrase = "Not completed before 9:00 PM today ($plannedDisplay)";
        } else {
            $d1 = strtotime($plannedIso);
            $d2 = strtotime($today);
            $daysOver = ($d1 !== false && $d2 !== false) ? max(1, (int)round(($d2 - $d1) / 86400)) : 1;
            $delayPhrase = "Overdue by $daysOver day(s) — Target was $plannedDisplay (9:00 PM) and still not Done";
        }

        $type = "process_red_alert:$sNo";
        $title = "RED ALERT: {$sNo}. {$row['process_name']} ({$row['job_id']})";
        $staffMsg = "{$row['customer_name']} • {$row['woodwork_category']} ({$row['wood_species']}) — $delayPhrase. Red Alert remains active until marked Done.{$assignedSuffix}{$placeSuffix}";
        // Privacy-safe message for production team
        $prodMsg = "{$row['woodwork_category']} ({$row['wood_species']}) — $delayPhrase. Mark process Done in Production App to clear Red Alert.{$placeSuffix}";

        // Send Red Alert notification to Production Team
        foreach (resolveProductionRecipientsPhp($row, $prodUsers, $activeProdSet) as $pid) {
            insertNotificationWithPushPhp($pdo, $ins, $pid, $orderId, $sNo, $type, $title, $prodMsg, $today);
        }

        // Send Red Alert notification to Sales Team
        foreach ($salesUsers as $sid) {
            insertNotificationWithPushPhp($pdo, $ins, (int)$sid, $orderId, $sNo, $type, $title, $staffMsg, $today);
        }

        // Send Red Alert notification to Owner & Admin
        foreach ($owners as $ownerId) {
            insertNotificationWithPushPhp($pdo, $ins, (int)$ownerId, $orderId, $sNo, $type, $title, $staffMsg, $today);
        }
    }
}

function getActiveProcessAlertsForUserPhp(PDO $pdo, array $authUser): array {
    ensureAppSchemaPhp($pdo);
    backfillProcessPlannedDatesIsoPhp($pdo);

    $role = (string)($authUser['role'] ?? '');
    $userId = (int)($authUser['id'] ?? 0);
    $isProduction = ($role === 'production');
    $today = date('Y-m-d');
    $currentHour = (int)date('H');

    $custCol = $isProduction ? '' : ', c.name AS customer_name';
    $custJoin = $isProduction ? '' : 'JOIN customers c ON c.id = o.customer_id';

    $sql = "SELECT s.order_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                   s.actual_date, s.notify_enabled, s.notify_message,
                   o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                   o.expected_delivery_date, o.assigned_production_user_id,
                   pu.name AS assigned_production_user_name
                   $custCol
            FROM order_process_steps s
            JOIN orders o ON o.id = s.order_id
            $custJoin
            LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
            WHERE s.s_no >= 6
              AND s.planned_date_iso IS NOT NULL
              AND s.planned_date_iso <= ?
              AND (s.actual_date IS NULL OR TRIM(s.actual_date) = '' OR TRIM(s.actual_date) = '-')";
    $params = [$today];

    if ($isProduction) {
        $sql .= ' AND o.is_dispatched = 1 AND (o.assigned_production_user_id = ? OR o.assigned_production_user_id IS NULL)';
        $params[] = $userId;
    }

    $sql .= ' ORDER BY s.planned_date_iso ASC, s.order_id ASC, s.s_no ASC LIMIT 200';
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll();

    $redAlerts = [];
    $dueToday = [];
    $redOrderSet = [];

    foreach ($rows as $r) {
        $eval = evaluateProcessStepStatusPhp($r, $today, $currentHour);
        if (!empty($eval['is_red_alert'])) {
            $redAlerts[] = $eval;
            $redOrderSet[(int)$eval['order_id']] = true;
        } elseif (!empty($eval['is_due_today'])) {
            $dueToday[] = $eval;
        }
    }

    return [
        'red_alerts' => $redAlerts,
        'red_alert_count' => count($redAlerts),
        'red_alert_order_count' => count($redOrderSet),
        'due_today_steps' => $dueToday,
        'due_today_count' => count($dueToday),
    ];
}

function syncDeliveryNotificationsPhp(PDO $pdo): void {
    ensureAppSchemaPhp($pdo);

    // Sync Process Date reminders, Custom Scheduled Notifications, and 9:00 PM Red Alerts
    syncProcessAndScheduledNotificationsPhp($pdo);

    // Mark pre-delivery / due-reached notifications read once order reaches Stage 8 (Completed)
    $pdo->exec(
        "UPDATE notifications n
         JOIN orders o ON o.id = n.order_id
         SET n.is_read = 1
         WHERE o.current_stage >= 8
           AND n.is_read = 0
           AND n.type IN ('pre_delivery_2d', 'delivery_reached')"
    );

    $ordersStmt = $pdo->query(
        'SELECT o.id, o.job_id, o.woodwork_category, o.wood_species, o.expected_delivery_date,
                o.current_stage, o.current_stage_name, o.assigned_production_user_id, o.production_place,
                o.is_dispatched,
                c.name AS customer_name,
                pu.name AS assigned_production_user_name,
                DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left
         FROM orders o
         JOIN customers c ON c.id = o.customer_id
         LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
         WHERE o.current_stage < 8
           AND DATEDIFF(o.expected_delivery_date, CURDATE()) <= 2'
    );
    $dueOrders = $ordersStmt->fetchAll();
    if (!$dueOrders) {
        return;
    }

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $prodUsers = $pdo->query("SELECT id FROM users WHERE role = 'production' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $activeProdSet = array_flip(array_map('intval', $prodUsers));

    $ins = $pdo->prepare(
        'INSERT IGNORE INTO notifications (user_id, order_id, process_s_no, type, title, message, notify_for_date)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );

    foreach ($dueOrders as $o) {
        $orderId = (int)$o['id'];
        $daysLeft = (int)$o['days_left'];
        $deliveryDate = (string)$o['expected_delivery_date'];
        $place = trim((string)($o['production_place'] ?? ''));
        $assignedName = trim((string)($o['assigned_production_user_name'] ?? ''));

        $placeSuffix = $place !== '' ? " • Place: $place" : '';
        $assignedSuffix = $assignedName !== '' ? " • Assigned: $assignedName" : '';

        if ($daysLeft > 0) {
            $type = 'pre_delivery_2d';
            $dayPhrase = $daysLeft === 1 ? 'tomorrow' : "in $daysLeft days";
            $ownerTitle = "Delivery $dayPhrase: {$o['job_id']}";
            $ownerMsg = "{$o['customer_name']} • {$o['woodwork_category']} ({$o['wood_species']}) is not completed (Stage {$o['current_stage']}/8: {$o['current_stage_name']}). Delivery: $deliveryDate{$assignedSuffix}{$placeSuffix}";
            $prodTitle = "Reminder ($dayPhrase): Job {$o['job_id']}";
            $prodMsg = "{$o['woodwork_category']} ({$o['wood_species']}) is at Stage {$o['current_stage']}/8 ({$o['current_stage_name']}). Target Delivery: $deliveryDate{$placeSuffix}";
        } else {
            $type = 'delivery_reached';
            $overduePhrase = $daysLeft === 0 ? 'Delivery date reached today' : ('Overdue by ' . abs($daysLeft) . ' day(s)');
            $ownerTitle = "$overduePhrase (Incomplete): {$o['job_id']}";
            $ownerMsg = "{$o['customer_name']} • {$o['woodwork_category']} is still at Stage {$o['current_stage']}/8 ({$o['current_stage_name']}). Delivery Date: $deliveryDate{$assignedSuffix}{$placeSuffix}";
            $prodTitle = "$overduePhrase: Job {$o['job_id']}";
            $prodMsg = "{$o['woodwork_category']} ({$o['wood_species']}) is NOT completed (Stage {$o['current_stage']}/8: {$o['current_stage_name']}). Target Date: $deliveryDate{$placeSuffix}";
        }

        foreach ($owners as $ownerId) {
            insertNotificationWithPushPhp($pdo, $ins, (int)$ownerId, $orderId, null, $type, $ownerTitle, $ownerMsg, $deliveryDate);
        }

        foreach (resolveProductionRecipientsPhp($o, $prodUsers, $activeProdSet) as $pid) {
            insertNotificationWithPushPhp($pdo, $ins, $pid, $orderId, null, $type, $prodTitle, $prodMsg, $deliveryDate);
        }
    }
}

function notifyOrderAssignedPhp(PDO $pdo, array $order): void {
    ensureAppSchemaPhp($pdo);
    $prodId = !empty($order['assigned_production_user_id']) ? (int)$order['assigned_production_user_id'] : 0;
    if ($prodId <= 0) return;

    $place = trim((string)($order['production_place'] ?? ''));
    $placeSuffix = $place !== '' ? " • Place: $place" : '';
    $title = "New Job Assigned: {$order['job_id']}";
    $msg = "{$order['woodwork_category']} ({$order['wood_species']}) • Target Delivery: {$order['expected_delivery_date']}{$placeSuffix}";

    $ins = $pdo->prepare(
        'INSERT IGNORE INTO notifications (user_id, order_id, process_s_no, type, title, message, notify_for_date)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );
    insertNotificationWithPushPhp($pdo, $ins, $prodId, (int)$order['id'], null, 'order_assigned', $title, $msg, (string)$order['expected_delivery_date']);
}

function notifyBlockerFlaggedPhp(PDO $pdo, int $orderId, string $note): void {
    ensureAppSchemaPhp($pdo);
    $stmt = $pdo->prepare(
        'SELECT o.id, o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                c.name AS customer_name
         FROM orders o
         JOIN customers c ON c.id = o.customer_id
         WHERE o.id = ? LIMIT 1'
    );
    $stmt->execute([$orderId]);
    $o = $stmt->fetch();
    if (!$o) return;

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $salesUsers = $pdo->query("SELECT id FROM users WHERE role = 'sales' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $recipients = array_unique(array_map('intval', array_merge($owners, $salesUsers)));
    if (!$recipients) return;

    $place = trim((string)($o['production_place'] ?? ''));
    $placeSuffix = $place !== '' ? " • Place: $place" : '';
    $title = "WORKSHOP BLOCKER: {$o['job_id']}";
    $msg = "{$o['customer_name']} • {$o['woodwork_category']} ({$o['wood_species']}) — Issue: $note{$placeSuffix}";
    $today = date('Y-m-d');

    $ins = $pdo->prepare(
        'INSERT IGNORE INTO notifications (user_id, order_id, process_s_no, type, title, message, notify_for_date)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );
    foreach ($recipients as $uid) {
        insertNotificationWithPushPhp($pdo, $ins, $uid, $orderId, null, 'workshop_blocker', $title, $msg, $today);
    }
}

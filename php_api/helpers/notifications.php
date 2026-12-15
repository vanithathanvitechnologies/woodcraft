<?php
require_once __DIR__ . '/process_steps.php';
require_once __DIR__ . '/firebase_fcm.php';

function resolveProductionRecipientsPhp(array $orderRow, array $prodUsers, array $activeProdSet): array {
    if (empty($orderRow['is_dispatched'])) {
        return [];
    }
    $assignedProdId = !empty($orderRow['assigned_production_user_id']) ? (int)$orderRow['assigned_production_user_id'] : null;
    if ($assignedProdId !== null && isset($activeProdSet[$assignedProdId])) {
        return [$assignedProdId];
    }
    // Strictly send ONLY to the specifically assigned production member (never broadcast unassigned jobs)
    return [];
}

function resolveSalesRecipientPhp(array $orderRow, array $activeSalesSet): array {
    $salesUserId = !empty($orderRow['sales_user_id']) ? (int)$orderRow['sales_user_id'] : null;
    if ($salesUserId !== null && isset($activeSalesSet[$salesUserId])) {
        return [$salesUserId];
    }
    return [];
}

function getBaseNotificationTypePhp(string $type): string {
    if (strpos($type, 'process_red_alert:') === 0) return 'process_red_alert';
    if (strpos($type, 'process_due:') === 0) return 'process_due';
    if (strpos($type, 'custom_reminder:') === 0) return 'custom_reminder';
    if (strpos($type, 'stage_update:') === 0) return 'stage_update';
    if (strpos($type, 'process_done:') === 0) return 'process_done';
    if (strpos($type, 'process_reverted:') === 0) return 'process_reverted';
    if (strpos($type, 'delivery_update:') === 0) return 'delivery_update';
    if (strpos($type, 'blocker:') === 0) return 'order_blocker';
    if (strpos($type, 'progress_photo:') === 0) return 'progress_photo';
    return $type;
}

/**
 * Inserts a staff notification row (deduplicated by unique key) and, when newly inserted,
 * immediately dispatches a Firebase Cloud Messaging (FCM v1) push notification to all
 * active registered devices of that user.
 */
function insertAndPushStaffNotificationPhp(
    PDO $pdo,
    int $userId,
    int $orderId,
    ?int $processSno,
    string $type,
    string $title,
    string $message,
    ?string $notifyForDate = null,
    array $extraData = [],
    bool $isUrgent = false
): array {
    if ($userId <= 0 || $orderId <= 0) {
        return ['inserted' => false, 'fcm_sent' => 0];
    }

    $ins = $pdo->prepare(
        'INSERT IGNORE INTO notifications (user_id, order_id, process_s_no, type, title, message, notify_for_date)
         VALUES (?, ?, ?, ?, ?, ?, ?)'
    );
    $ins->execute([$userId, $orderId, $processSno, substr($type, 0, 50), mb_substr($title, 0, 180), $message, $notifyForDate]);

    if ($ins->rowCount() <= 0) {
        return ['inserted' => false, 'fcm_sent' => 0];
    }

    $notifId = (int)$pdo->lastInsertId();
    $baseType = getBaseNotificationTypePhp($type);
    $payloadData = array_merge([
        'notification_id' => $notifId,
        'order_id' => $orderId,
        'type' => $type,
        'base_type' => $baseType,
        'process_s_no' => $processSno !== null ? (string)$processSno : '',
    ], $extraData);

    $fcmRes = sendFcmToStaffUserPhp($pdo, $userId, $title, $message, $payloadData, $isUrgent);

    if ($notifId > 0) {
        try {
            $status = (string)($fcmRes['status'] ?? 'unknown');
            $sentAt = ($status === 'sent') ? date('Y-m-d H:i:s') : null;
            $pdo->prepare('UPDATE notifications SET fcm_sent_at = ?, fcm_status = ? WHERE id = ?')
                ->execute([$sentAt, substr($status, 0, 40), $notifId]);
        } catch (Throwable $e) {
            // Ignore status write error
        }
    }

    return [
        'inserted' => true,
        'notification_id' => $notifId,
        'fcm_sent' => (int)($fcmRes['sent'] ?? 0),
        'fcm_status' => (string)($fcmRes['status'] ?? ''),
    ];
}

function fetchOrderForNotificationPhp(PDO $pdo, int $orderId): ?array {
    $stmt = $pdo->prepare(
        'SELECT o.*, c.name AS customer_name, c.mobile AS customer_mobile,
                pu.name AS assigned_production_user_name
         FROM orders o
         JOIN customers c ON c.id = o.customer_id
         LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
         WHERE o.id = ? LIMIT 1'
    );
    $stmt->execute([$orderId]);
    $row = $stmt->fetch();
    return $row ?: null;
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

function syncProcessAndScheduledNotificationsPhp(PDO $pdo): array {
    ensureAppSchemaPhp($pdo);
    backfillProcessPlannedDatesIsoPhp($pdo);

    $today = date('Y-m-d');
    $currentHour = (int)date('H');
    $newCount = 0;
    $fcmSentCount = 0;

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
    $activeSalesSet = array_flip(array_map('intval', $salesUsers));
    $activeProdSet = array_flip(array_map('intval', $prodUsers));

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
        $extra = ['job_id' => (string)$row['job_id']];

        if (!empty($row['notify_owner'])) {
            $ownerTitle = "Process Scheduled ($plannedDisplay): {$sNo}. {$row['process_name']} ({$row['job_id']})";
            $ownerMsg = "{$row['customer_name']} • {$row['woodwork_category']} ({$row['wood_species']}) — Process \"{$row['process_name']}\" is scheduled for $plannedDisplay (complete before 9:00 PM).{$noteSuffix}{$assignedSuffix}{$placeSuffix}";
            foreach ($owners as $ownerId) {
                $r = insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, $sNo, $type, $ownerTitle, $ownerMsg, $plannedIso, $extra, false);
                if ($r['inserted']) $newCount++;
                $fcmSentCount += $r['fcm_sent'];
            }
        }

        if (!empty($row['notify_production'])) {
            $prodTitle = "Scheduled Process ($plannedDisplay): {$sNo}. {$row['process_name']} ({$row['job_id']})";
            // STRICT PRIVACY: Never include customer name, mobile, address, or pricing for production team
            $prodMsg = "{$row['woodwork_category']} ({$row['wood_species']}) — Process \"{$row['process_name']}\" is due on $plannedDisplay. Please complete & mark Done before 9:00 PM.{$noteSuffix}{$placeSuffix}";
            foreach (resolveProductionRecipientsPhp($row, $prodUsers, $activeProdSet) as $pid) {
                $r = insertAndPushStaffNotificationPhp($pdo, $pid, $orderId, $sNo, $type, $prodTitle, $prodMsg, $plannedIso, $extra, false);
                if ($r['inserted']) $newCount++;
                $fcmSentCount += $r['fcm_sent'];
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
            $extra = ['job_id' => (string)$cn['job_id']];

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
                    $r = insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, $sNo, $type, $title, $ownerMsg, $notifyDate, $extra, false);
                    if ($r['inserted']) $newCount++;
                    $fcmSentCount += $r['fcm_sent'];
                }
            }

            if (!empty($cn['send_to_production'])) {
                // STRICT PRIVACY: No customer info for production
                $prodMsg = "{$cn['woodwork_category']} ({$cn['wood_species']}) • {$procPrefix}{$rawBody}{$placeSuffix}";
                foreach (resolveProductionRecipientsPhp($cn, $prodUsers, $activeProdSet) as $pid) {
                    $r = insertAndPushStaffNotificationPhp($pdo, $pid, $orderId, $sNo, $type, $title, $prodMsg, $notifyDate, $extra, false);
                    if ($r['inserted']) $newCount++;
                    $fcmSentCount += $r['fcm_sent'];
                }
            }

            $markSent->execute([$nowStr, $schedId]);
        }
    } catch (Throwable $e) {
        // Ignore if table not initialized
    }

    // 4. 9:00 PM RED ALERT Notifications: Any process with a set date not marked Done by 9:00 PM IST
    if ($currentHour >= PROCESS_DEADLINE_HOUR) {
        $redSql = "SELECT s.order_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                          o.job_id, o.woodwork_category, o.wood_species, o.production_place,
                          o.sales_user_id, o.assigned_production_user_id, o.is_dispatched,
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
                          o.sales_user_id, o.assigned_production_user_id, o.is_dispatched,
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
        $extra = ['job_id' => (string)$row['job_id']];

        // Urgent Red Alert Firebase push to Production Team
        foreach (resolveProductionRecipientsPhp($row, $prodUsers, $activeProdSet) as $pid) {
            $r = insertAndPushStaffNotificationPhp($pdo, $pid, $orderId, $sNo, $type, $title, $prodMsg, $today, $extra, true);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }

        // Urgent Red Alert Firebase push ONLY to the Sales user who created this order
        foreach (resolveSalesRecipientPhp($row, $activeSalesSet) as $sid) {
            $r = insertAndPushStaffNotificationPhp($pdo, $sid, $orderId, $sNo, $type, $title, $staffMsg, $today, $extra, true);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }

        // Urgent Red Alert Firebase push to Owner & Admin
        foreach ($owners as $ownerId) {
            $r = insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, $sNo, $type, $title, $staffMsg, $today, $extra, true);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }
    }

    return ['new_notifications' => $newCount, 'fcm_sent' => $fcmSentCount];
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
        $sql .= ' AND o.is_dispatched = 1 AND o.assigned_production_user_id = ?';
        $params[] = $userId;
    } elseif ($role === 'sales') {
        $sql .= ' AND o.sales_user_id = ?';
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

function syncDeliveryNotificationsPhp(PDO $pdo): array {
    ensureAppSchemaPhp($pdo);

    // Sync Process Date reminders, Custom Scheduled Notifications, and 9:00 PM Red Alerts
    $procSummary = syncProcessAndScheduledNotificationsPhp($pdo);
    $newCount = (int)($procSummary['new_notifications'] ?? 0);
    $fcmSentCount = (int)($procSummary['fcm_sent'] ?? 0);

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
                o.current_stage, o.current_stage_name, o.sales_user_id, o.assigned_production_user_id, o.production_place,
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
        return ['new_notifications' => $newCount, 'fcm_sent' => $fcmSentCount];
    }

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $salesUsers = $pdo->query("SELECT id FROM users WHERE role = 'sales' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $prodUsers = $pdo->query("SELECT id FROM users WHERE role = 'production' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    $activeSalesSet = array_flip(array_map('intval', $salesUsers));
    $activeProdSet = array_flip(array_map('intval', $prodUsers));

    foreach ($dueOrders as $o) {
        $orderId = (int)$o['id'];
        $daysLeft = (int)$o['days_left'];
        $deliveryDate = (string)$o['expected_delivery_date'];
        $place = trim((string)($o['production_place'] ?? ''));
        $assignedName = trim((string)($o['assigned_production_user_name'] ?? ''));

        $placeSuffix = $place !== '' ? " • Place: $place" : '';
        $assignedSuffix = $assignedName !== '' ? " • Assigned: $assignedName" : '';
        $extra = ['job_id' => (string)$o['job_id']];
        $isUrgent = ($daysLeft <= 0);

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
            $r = insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, null, $type, $ownerTitle, $ownerMsg, $deliveryDate, $extra, $isUrgent);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }

        foreach (resolveSalesRecipientPhp($o, $activeSalesSet) as $sid) {
            $r = insertAndPushStaffNotificationPhp($pdo, $sid, $orderId, null, $type, $ownerTitle, $ownerMsg, $deliveryDate, $extra, $isUrgent);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }

        foreach (resolveProductionRecipientsPhp($o, $prodUsers, $activeProdSet) as $pid) {
            $r = insertAndPushStaffNotificationPhp($pdo, $pid, $orderId, null, $type, $prodTitle, $prodMsg, $deliveryDate, $extra, $isUrgent);
            if ($r['inserted']) $newCount++;
            $fcmSentCount += $r['fcm_sent'];
        }
    }

    return ['new_notifications' => $newCount, 'fcm_sent' => $fcmSentCount];
}

function notifyOrderAssignedPhp(PDO $pdo, array $order): void {
    ensureAppSchemaPhp($pdo);
    $prodId = !empty($order['assigned_production_user_id']) ? (int)$order['assigned_production_user_id'] : 0;
    if ($prodId <= 0) return;

    $place = trim((string)($order['production_place'] ?? ''));
    $placeSuffix = $place !== '' ? " • Place: $place" : '';
    $title = "New Job Assigned: {$order['job_id']}";
    // STRICT PRIVACY: Never include customer details for production team
    $msg = "{$order['woodwork_category']} ({$order['wood_species']}) • Target Delivery: {$order['expected_delivery_date']}{$placeSuffix}";

    insertAndPushStaffNotificationPhp(
        $pdo,
        $prodId,
        (int)$order['id'],
        null,
        'order_assigned',
        $title,
        $msg,
        (string)($order['expected_delivery_date'] ?? date('Y-m-d')),
        ['job_id' => (string)($order['job_id'] ?? '')],
        false
    );
}

/**
 * Push Firebase notification when a new order is placed:
 *  - Owner & Admin get a new order alert
 *  - Customer gets an Order Confirmed push in Customer App
 */
function notifyOrderCreatedPhp(PDO $pdo, array $order): void {
    ensureAppSchemaPhp($pdo);
    $orderId = (int)($order['id'] ?? 0);
    if ($orderId <= 0) return;

    $jobId = (string)($order['job_id'] ?? ('Order #' . $orderId));
    $custName = trim((string)($order['customer_name'] ?? 'Customer'));
    $cat = trim((string)($order['woodwork_category'] ?? 'Woodwork'));
    $wood = trim((string)($order['wood_species'] ?? ''));
    $qty = (int)($order['quantity'] ?? 1);
    $jobCount = (int)($order['job_count'] ?? 1);
    $delDate = (string)($order['expected_delivery_date'] ?? '');
    $place = trim((string)($order['production_place'] ?? ''));
    $assignedName = trim((string)($order['assigned_production_user_name'] ?? ''));

    $jobsPhrase = $jobCount > 1 ? "$jobCount Jobs ($qty Nos)" : "Qty $qty";
    $ownerTitle = "New Order Placed: $jobId";
    $ownerMsg = "$custName • $cat" . ($wood !== '' ? " ($wood)" : '') . " • $jobsPhrase"
        . ($delDate !== '' ? " • Delivery: $delDate" : '')
        . ($assignedName !== '' ? " • Assigned: $assignedName" : '')
        . ($place !== '' ? " • Place: $place" : '');

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp(
            $pdo,
            (int)$ownerId,
            $orderId,
            null,
            'order_created',
            $ownerTitle,
            $ownerMsg,
            date('Y-m-d'),
            ['job_id' => $jobId],
            false
        );
    }

    // Push to Customer App
    $customerId = (int)($order['customer_id'] ?? 0);
    if ($customerId > 0) {
        $custTitle = "Order Confirmed: $jobId";
        $custMsg = "Thank you, $custName! Your Suresh Timbers order ($cat • $jobsPhrase) has been received."
            . ($delDate !== '' ? " Expected delivery: $delDate." : '');
        sendFcmToCustomerPhp($pdo, $customerId, $custTitle, $custMsg, [
            'order_id' => $orderId,
            'job_id' => $jobId,
            'type' => 'order_created',
            'base_type' => 'order_created',
        ], false);
    }
}

/**
 * Push Firebase notification when Production updates the 8-stage progress:
 *  - Owner & Admin + Order's Sales creator + Customer App
 */
function notifyProductionStageUpdatePhp(PDO $pdo, int $orderId, int $stageNum, string $stageName, string $notes = '', string $actorName = ''): void {
    ensureAppSchemaPhp($pdo);
    $order = fetchOrderForNotificationPhp($pdo, $orderId);
    if (!$order) return;

    $jobId = (string)$order['job_id'];
    $custName = (string)$order['customer_name'];
    $cat = (string)$order['woodwork_category'];
    $type = "stage_update:$stageNum";
    $today = date('Y-m-d');
    $noteSuffix = trim($notes) !== '' ? " • $notes" : '';
    $actorSuffix = trim($actorName) !== '' ? " (by $actorName)" : '';

    $title = "Stage $stageNum/8: $stageName ($jobId)";
    $staffMsg = "$custName • $cat moved to Stage $stageNum/8 ($stageName)$actorSuffix$noteSuffix";

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, null, $type, $title, $staffMsg, $today, ['job_id' => $jobId, 'stage_number' => $stageNum], false);
    }

    $salesId = (int)($order['sales_user_id'] ?? 0);
    if ($salesId > 0) {
        insertAndPushStaffNotificationPhp($pdo, $salesId, $orderId, null, $type, $title, $staffMsg, $today, ['job_id' => $jobId, 'stage_number' => $stageNum], false);
    }

    $customerId = (int)($order['customer_id'] ?? 0);
    if ($customerId > 0) {
        $custTitle = $stageNum >= 8
            ? "Order Ready for Delivery: $jobId"
            : "Order Progress ($stageNum/8): $stageName";
        $custMsg = "Your order $jobId ($cat) is now at: $stageName." . (trim($notes) !== '' ? " $notes" : '');
        sendFcmToCustomerPhp($pdo, $customerId, $custTitle, $custMsg, [
            'order_id' => $orderId,
            'job_id' => $jobId,
            'type' => $type,
            'base_type' => 'stage_update',
            'stage_number' => $stageNum,
        ], false);
    }
}

/**
 * Push urgent Firebase alert when Workshop raises or resolves a Blocker / Hold.
 */
function notifyProductionBlockerPhp(PDO $pdo, int $orderId, bool $resolved, string $note, string $actorName = ''): void {
    ensureAppSchemaPhp($pdo);
    $order = fetchOrderForNotificationPhp($pdo, $orderId);
    if (!$order) return;

    $jobId = (string)$order['job_id'];
    $custName = (string)$order['customer_name'];
    $cat = (string)$order['woodwork_category'];
    $type = ($resolved ? 'blocker:res:' : 'blocker:new:') . substr((string)time(), -6);
    $today = date('Y-m-d');
    $actorSuffix = trim($actorName) !== '' ? " (by $actorName)" : '';

    $title = $resolved
        ? "Workshop Hold Resolved: $jobId"
        : "WORKSHOP HOLD / BLOCKER: $jobId";
    $msg = $resolved
        ? "$custName • $cat — Workshop blocker has been resolved$actorSuffix."
        : "$custName • $cat — Blocker reported$actorSuffix: $note";

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, null, $type, $title, $msg, $today, ['job_id' => $jobId], !$resolved);
    }

    $salesId = (int)($order['sales_user_id'] ?? 0);
    if ($salesId > 0) {
        insertAndPushStaffNotificationPhp($pdo, $salesId, $orderId, null, $type, $title, $msg, $today, ['job_id' => $jobId], !$resolved);
    }
}

/**
 * Push Firebase notification when a 31-step workshop process is marked Done or Reverted to Pending.
 */
function notifyProcessStepActionPhp(PDO $pdo, int $orderId, int $sNo, bool $isReverted, bool $isDone, string $reason = '', string $actorName = ''): void {
    if (!$isReverted && !$isDone) return;
    ensureAppSchemaPhp($pdo);
    $order = fetchOrderForNotificationPhp($pdo, $orderId);
    if (!$order) return;

    $jobId = (string)$order['job_id'];
    $procName = TRACKABLE_PROCESS_STEPS[$sNo] ?? "Process #$sNo";
    $custName = (string)$order['customer_name'];
    $cat = (string)$order['woodwork_category'];
    $today = date('Y-m-d');
    $actorSuffix = trim($actorName) !== '' ? " by $actorName" : '';

    if ($isReverted) {
        $type = "process_reverted:$sNo:" . substr((string)time(), -4);
        $title = "Process Reverted: #$sNo $procName ($jobId)";
        $staffMsg = "$custName • $cat — #$sNo $procName reverted to Pending$actorSuffix" . (trim($reason) !== '' ? " (Reason: $reason)" : '');
        $prodMsg = "$cat — #$sNo $procName reverted to Pending$actorSuffix" . (trim($reason) !== '' ? " (Reason: $reason)" : '');
    } else {
        $type = "process_done:$sNo";
        $title = "Process Done: #$sNo $procName ($jobId)";
        $staffMsg = "$custName • $cat — #$sNo $procName completed$actorSuffix.";
        $prodMsg = '';
    }

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, $sNo, $type, $title, $staffMsg, $today, ['job_id' => $jobId], $isReverted);
    }

    $salesId = (int)($order['sales_user_id'] ?? 0);
    if ($salesId > 0) {
        insertAndPushStaffNotificationPhp($pdo, $salesId, $orderId, $sNo, $type, $title, $staffMsg, $today, ['job_id' => $jobId], $isReverted);
    }

    if ($isReverted && !empty($order['assigned_production_user_id'])) {
        insertAndPushStaffNotificationPhp($pdo, (int)$order['assigned_production_user_id'], $orderId, $sNo, $type, $title, $prodMsg, $today, ['job_id' => $jobId], true);
    }
}

/**
 * Push Firebase notification when Half Delivery / Full Delivery status is updated:
 *  - Owner, Admin, Sales creator, AND Customer App!
 */
function notifyDeliveryStatusUpdatedPhp(PDO $pdo, array $order, string $status, int $deliveredQty, string $notes = ''): void {
    ensureAppSchemaPhp($pdo);
    $orderId = (int)($order['id'] ?? 0);
    if ($orderId <= 0) return;

    $jobId = (string)($order['job_id'] ?? '');
    $custName = (string)($order['customer_name'] ?? 'Customer');
    $cat = (string)($order['woodwork_category'] ?? 'Woodwork');
    $totalQty = max(1, (int)($order['quantity'] ?? 1));
    $label = $status === 'full_delivery'
        ? 'Full Delivery Completed'
        : ($status === 'half_delivery' ? 'Half Delivery Dispatched' : 'Delivery Status Pending');
    $qtyInfo = $deliveredQty > 0 ? " ($deliveredQty/$totalQty items)" : '';
    $noteSuffix = trim($notes) !== '' ? " • $notes" : '';
    $type = "delivery_update:$status";
    $today = date('Y-m-d');

    $title = "$label: $jobId";
    $staffMsg = "$custName • $cat — $label$qtyInfo$noteSuffix";

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, null, $type, $title, $staffMsg, $today, ['job_id' => $jobId, 'delivery_status' => $status], false);
    }

    $salesId = (int)($order['sales_user_id'] ?? 0);
    if ($salesId > 0) {
        insertAndPushStaffNotificationPhp($pdo, $salesId, $orderId, null, $type, $title, $staffMsg, $today, ['job_id' => $jobId, 'delivery_status' => $status], false);
    }

    $customerId = (int)($order['customer_id'] ?? 0);
    if ($customerId > 0 && $status !== 'pending') {
        $custMsg = "Your Suresh Timbers order $jobId ($cat): $label$qtyInfo.$noteSuffix";
        sendFcmToCustomerPhp($pdo, $customerId, $title, $custMsg, [
            'order_id' => $orderId,
            'job_id' => $jobId,
            'type' => $type,
            'base_type' => 'delivery_update',
            'delivery_status' => $status,
        ], false);
    }
}

/**
 * Push Firebase notification when workshop uploads a new progress photo.
 */
function notifyProgressPhotoUploadedPhp(PDO $pdo, int $orderId, string $stageName, string $caption = ''): void {
    ensureAppSchemaPhp($pdo);
    $order = fetchOrderForNotificationPhp($pdo, $orderId);
    if (!$order) return;

    $jobId = (string)$order['job_id'];
    $custName = (string)$order['customer_name'];
    $cat = (string)$order['woodwork_category'];
    $type = 'progress_photo:' . substr((string)time(), -6);
    $today = date('Y-m-d');
    $capText = trim($caption) !== '' ? $caption : "New workshop progress photo at $stageName";

    $title = "New Progress Photo: $jobId";
    $staffMsg = "$custName • $cat ($stageName) — $capText";

    $owners = $pdo->query("SELECT id FROM users WHERE role IN ('owner', 'admin') AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($owners as $ownerId) {
        insertAndPushStaffNotificationPhp($pdo, (int)$ownerId, $orderId, null, $type, $title, $staffMsg, $today, ['job_id' => $jobId], false);
    }

    $customerId = (int)($order['customer_id'] ?? 0);
    if ($customerId > 0) {
        sendFcmToCustomerPhp($pdo, $customerId, "Workshop Photo Added: $jobId", "New photo uploaded for your $cat at $stageName. Open app to view!", [
            'order_id' => $orderId,
            'job_id' => $jobId,
            'type' => 'progress_photo',
            'base_type' => 'progress_photo',
        ], false);
    }
}

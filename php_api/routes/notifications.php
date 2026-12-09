<?php
require_once __DIR__ . '/../helpers/notifications.php';

function handleNotificationsRoutes(string $method, array $segments): void {
    $pdo = getDb();

    // Public cPanel Cron Job endpoint (key-protected) so 9 PM Red Alerts & scheduled reminders push even when all apps are closed:
    // Example cPanel Cron (every 15 mins): curl -s "https://ttbilling.in/woodcraft/api/notifications/cron?key=YOUR_FCM_CRON_KEY"
    if (($method === 'GET' || $method === 'POST') && ($segments[0] ?? '') === 'cron') {
        $expectedKey = defined('FCM_CRON_KEY') ? (string)FCM_CRON_KEY : '';
        $providedKey = (string)($_GET['key'] ?? ($_SERVER['HTTP_X_CRON_KEY'] ?? ''));
        if ($expectedKey === '' || !hash_equals($expectedKey, $providedKey)) {
            jsonResponse(['success' => false, 'message' => 'Invalid cron key'], 403);
        }
        syncDeliveryNotificationsPhp($pdo);
        jsonResponse([
            'success' => true,
            'message' => 'Cron notifications synced & FCM push alerts dispatched',
            'fcm_configured' => fcmIsConfiguredPhp(),
            'server_time' => date('Y-m-d H:i:s'),
        ]);
    }

    // Optional cron/trigger sync endpoint: GET/POST /api/notifications/sync
    if (($method === 'GET' || $method === 'POST') && ($segments[0] ?? '') === 'sync') {
        $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
        syncDeliveryNotificationsPhp($pdo);
        $alerts = getActiveProcessAlertsForUserPhp($pdo, $authUser);
        jsonResponse([
            'success' => true,
            'message' => 'Notifications & 9 PM process red alerts synced',
            'server_time' => date('Y-m-d H:i:s'),
            'red_alert_count' => $alerts['red_alert_count'],
            'red_alert_order_count' => $alerts['red_alert_order_count'],
            'due_today_count' => $alerts['due_today_count'],
        ]);
    }

    $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
    $userId = (int)$authUser['id'];
    $role = (string)($authUser['role'] ?? '');

    // POST /api/notifications/register-token
    if ($method === 'POST' && ($segments[0] ?? '') === 'register-token') {
        $body = getJsonBody();
        $token = trim((string)($body['fcm_token'] ?? ''));
        $platform = trim((string)($body['platform'] ?? 'android'));
        $deviceInfo = isset($body['device_info']) ? (string)$body['device_info'] : null;
        if ($token === '') {
            jsonResponse(['success' => false, 'message' => 'fcm_token is required'], 400);
        }
        fcmRegisterTokenPhp($pdo, $userId, $token, $platform, $deviceInfo);
        jsonResponse([
            'success' => true,
            'message' => 'FCM token registered',
            'fcm_configured' => fcmIsConfiguredPhp(),
        ]);
    }

    // POST /api/notifications/unregister-token
    if ($method === 'POST' && ($segments[0] ?? '') === 'unregister-token') {
        $body = getJsonBody();
        $token = trim((string)($body['fcm_token'] ?? ''));
        if ($token !== '') {
            fcmUnregisterTokenPhp($pdo, $userId, $token);
        }
        jsonResponse(['success' => true, 'message' => 'FCM token unregistered']);
    }

    // POST /api/notifications/test-push
    if ($method === 'POST' && ($segments[0] ?? '') === 'test-push') {
        if (!fcmIsConfiguredPhp()) {
            jsonResponse([
                'success' => false,
                'message' => 'Firebase service account JSON not found at php_api/firebase-service-account.json',
            ], 400);
        }
        $sent = fcmSendToUserPhp(
            $pdo,
            $userId,
            'WoodCraft Push Test',
            'Firebase Push Notifications are active on this device!',
            ['type' => 'test_push']
        );
        jsonResponse([
            'success' => $sent > 0,
            'devices_notified' => $sent,
            'message' => $sent > 0
                ? "Test push sent to $sent device(s)"
                : 'No registered FCM tokens found for this user. Open the Staff App first.',
        ]);
    }

    // GET /api/notifications
    if ($method === 'GET' && !isset($segments[0])) {
        syncDeliveryNotificationsPhp($pdo);

        $isProduction = ($role === 'production');
        $custCol = $isProduction ? '' : ', c.name AS customer_name';
        $custJoin = $isProduction ? '' : 'LEFT JOIN customers c ON c.id = o.customer_id';

        $stmt = $pdo->prepare(
            "SELECT n.id, n.order_id, n.process_s_no, n.type, n.title, n.message, n.notify_for_date, n.is_read, n.created_at,
                    o.job_id, o.woodwork_category, o.wood_species, o.current_stage, o.current_stage_name,
                    o.expected_delivery_date, o.production_place, o.assigned_production_user_id
                    $custCol
             FROM notifications n
             JOIN orders o ON o.id = n.order_id
             $custJoin
             WHERE n.user_id = ?
             ORDER BY n.is_read ASC, n.created_at DESC
             LIMIT 80"
        );
        $stmt->execute([$userId]);
        $rows = $stmt->fetchAll();

        foreach ($rows as &$r) {
            $t = (string)($r['type'] ?? '');
            if (strpos($t, 'process_red_alert:') === 0) {
                $r['base_type'] = 'process_red_alert';
            } elseif (strpos($t, 'process_due:') === 0) {
                $r['base_type'] = 'process_due';
            } elseif (strpos($t, 'custom_reminder:') === 0) {
                $r['base_type'] = 'custom_reminder';
            } else {
                $r['base_type'] = $t;
            }
        }

        $unreadStmt = $pdo->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0');
        $unreadStmt->execute([$userId]);
        $unreadCount = (int)$unreadStmt->fetchColumn();

        // Incomplete orders to watch for 2-day-prior delivery reminders
        $watchOrders = [];
        if (in_array($role, ['owner', 'admin', 'production'], true)) {
            $wSql = 'SELECT o.id, o.job_id, o.woodwork_category, o.wood_species, o.created_at, o.expected_delivery_date,
                            o.current_stage, o.current_stage_name, o.production_place, o.assigned_production_user_id,
                            DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left'
                . ($isProduction ? '' : ', c.name AS customer_name')
                . ' FROM orders o '
                . ($isProduction ? '' : 'JOIN customers c ON c.id = o.customer_id ')
                . ' WHERE o.is_dispatched = 1 AND o.current_stage < 8';
            $wParams = [];
            if ($isProduction) {
                $wSql .= ' AND (o.assigned_production_user_id = ? OR o.assigned_production_user_id IS NULL)';
                $wParams[] = $userId;
            }
            $wSql .= ' ORDER BY o.expected_delivery_date ASC LIMIT 100';
            $wStmt = $pdo->prepare($wSql);
            $wStmt->execute($wParams);
            $watchOrders = $wStmt->fetchAll();
        }

        $liveAlerts = getActiveProcessAlertsForUserPhp($pdo, $authUser);

        jsonResponse([
            'success' => true,
            'unread_count' => $unreadCount,
            'notifications' => $rows,
            'scheduled_watch_orders' => $watchOrders,
            'red_alerts' => $liveAlerts['red_alerts'],
            'red_alert_count' => $liveAlerts['red_alert_count'],
            'red_alert_order_count' => $liveAlerts['red_alert_order_count'],
            'due_today_steps' => $liveAlerts['due_today_steps'],
            'due_today_count' => $liveAlerts['due_today_count'],
            'server_time' => date('Y-m-d H:i:s'),
        ]);
    }

    // POST /api/notifications/read-all
    if (($method === 'POST' || $method === 'PATCH') && ($segments[0] ?? '') === 'read-all') {
        $pdo->prepare('UPDATE notifications SET is_read = 1 WHERE user_id = ?')->execute([$userId]);
        jsonResponse(['success' => true, 'message' => 'All notifications marked as read']);
    }

    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

    // PATCH or POST /api/notifications/:id/read
    if (($method === 'PATCH' || $method === 'POST') && $id !== null && ($segments[1] ?? '') === 'read') {
        $pdo->prepare('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?')->execute([$id, $userId]);
        jsonResponse(['success' => true, 'message' => 'Notification marked as read']);
    }

    jsonResponse(['success' => false, 'message' => 'Notifications endpoint not found'], 404);
}

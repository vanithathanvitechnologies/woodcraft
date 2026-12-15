<?php
require_once __DIR__ . '/../helpers/notifications.php';

function handleNotificationsRoutes(string $method, array $segments): void {
    $pdo = getDb();

    // Cron endpoint for cPanel / external scheduler: GET or POST /api/notifications/cron?key=...
    if (($method === 'GET' || $method === 'POST') && ($segments[0] ?? '') === 'cron') {
        $expectedSecret = (defined('FCM_CRON_SECRET') && trim((string)FCM_CRON_SECRET) !== '')
            ? trim((string)FCM_CRON_SECRET)
            : 'woodcraft_fcm_cron_2026';
        $provided = trim((string)($_GET['key'] ?? $_POST['key'] ?? ''));
        $authorized = ($provided !== '' && hash_equals($expectedSecret, $provided));
        if (!$authorized) {
            requireRoles(['admin', 'owner']);
        }
        $summary = syncDeliveryNotificationsPhp($pdo);
        $fcmCfg = loadFirebaseConfigPhp($pdo);
        jsonResponse([
            'success' => true,
            'message' => 'Scheduled notifications & Firebase push alerts synced',
            'server_time' => date('Y-m-d H:i:s'),
            'firebase_configured' => !empty($fcmCfg['configured']),
            'fcm_enabled' => !empty($fcmCfg['enabled']),
            'new_notifications' => (int)($summary['new_notifications'] ?? 0),
            'fcm_sent' => (int)($summary['fcm_sent'] ?? 0),
        ]);
    }

    // Optional trigger sync endpoint: GET/POST /api/notifications/sync
    if (($method === 'GET' || $method === 'POST') && ($segments[0] ?? '') === 'sync') {
        $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
        $summary = syncDeliveryNotificationsPhp($pdo);
        $alerts = getActiveProcessAlertsForUserPhp($pdo, $authUser);
        $fcmCfg = loadFirebaseConfigPhp($pdo);
        jsonResponse([
            'success' => true,
            'message' => 'Notifications, 9 PM red alerts & Firebase pushes synced',
            'server_time' => date('Y-m-d H:i:s'),
            'firebase_configured' => !empty($fcmCfg['configured']),
            'fcm_enabled' => !empty($fcmCfg['enabled']),
            'new_notifications' => (int)($summary['new_notifications'] ?? 0),
            'fcm_sent' => (int)($summary['fcm_sent'] ?? 0),
            'red_alert_count' => $alerts['red_alert_count'],
            'red_alert_order_count' => $alerts['red_alert_order_count'],
            'due_today_count' => $alerts['due_today_count'],
        ]);
    }

    $authUser = requireRoles(['admin', 'owner', 'sales', 'production']);
    $userId = (int)$authUser['id'];
    $role = (string)($authUser['role'] ?? '');

    // POST /api/notifications/register-token — Register Staff App FCM device token
    if ($method === 'POST' && ($segments[0] ?? '') === 'register-token') {
        $body = getJsonBody();
        $token = trim((string)($body['fcm_token'] ?? $body['token'] ?? ''));
        if ($token === '' || strlen($token) < 20) {
            jsonResponse(['success' => false, 'message' => 'Valid fcm_token is required'], 400);
        }
        $platform = trim((string)($body['platform'] ?? 'android')) ?: 'android';
        $appId = trim((string)($body['app_id'] ?? 'staff_app')) ?: 'staff_app';
        $deviceName = isset($body['device_name']) ? trim((string)$body['device_name']) : null;

        registerFcmTokenPhp($pdo, 'staff', $userId, $token, $platform, $appId, $role, $deviceName);
        $fcmCfg = loadFirebaseConfigPhp($pdo);
        jsonResponse([
            'success' => true,
            'message' => 'Firebase push token registered',
            'firebase_configured' => !empty($fcmCfg['configured']),
        ]);
    }

    // POST /api/notifications/unregister-token — Deactivate Staff App FCM token on logout
    if ($method === 'POST' && ($segments[0] ?? '') === 'unregister-token') {
        $body = getJsonBody();
        $token = trim((string)($body['fcm_token'] ?? $body['token'] ?? ''));
        if ($token !== '') {
            unregisterFcmTokenPhp($pdo, $token);
        }
        jsonResponse(['success' => true, 'message' => 'Firebase push token unregistered']);
    }

    // POST /api/notifications/test-push — Admin / Owner sends a test Firebase push notification
    if ($method === 'POST' && ($segments[0] ?? '') === 'test-push') {
        if (!in_array($role, ['admin', 'owner'], true)) {
            jsonResponse(['success' => false, 'message' => 'Only Admin or Owner can send test Firebase notifications'], 403);
        }
        $body = getJsonBody();
        $title = trim((string)($body['title'] ?? 'WoodCraft Firebase Test Alert'));
        $message = trim((string)($body['message'] ?? 'Firebase Cloud Messaging (FCM v1) is connected and working!'));
        $targetCustomerId = !empty($body['customer_id']) ? (int)$body['customer_id'] : 0;
        $targetUserId = !empty($body['user_id']) ? (int)$body['user_id'] : 0;
        $broadcastAllStaff = !empty($body['broadcast_all_staff']);

        $fcmCfg = loadFirebaseConfigPhp($pdo, true);
        if (empty($fcmCfg['configured'])) {
            jsonResponse([
                'success' => false,
                'message' => 'Firebase Service Account JSON is not configured yet. Upload or paste it in Master Settings → Firebase Push Notifications first.',
            ], 400);
        }

        if ($targetCustomerId > 0) {
            $res = sendFcmToCustomerPhp($pdo, $targetCustomerId, $title, $message, ['type' => 'test_push', 'base_type' => 'test_push'], false);
        } elseif ($broadcastAllStaff) {
            $tokens = $pdo->query("SELECT fcm_token FROM fcm_device_tokens WHERE recipient_type = 'staff' AND is_active = 1")->fetchAll(PDO::FETCH_COLUMN);
            $res = sendFcmToTokensPhp($pdo, $tokens, $title, $message, ['type' => 'test_push', 'base_type' => 'test_push', 'target_app' => 'staff_app'], false);
        } else {
            $uid = $targetUserId > 0 ? $targetUserId : $userId;
            $res = sendFcmToStaffUserPhp($pdo, $uid, $title, $message, ['type' => 'test_push', 'base_type' => 'test_push'], false);
            if (($res['status'] ?? '') === 'no_tokens' && $targetUserId === 0) {
                // Fallback: test against all active staff tokens if current web admin has no mobile token
                $tokens = $pdo->query("SELECT fcm_token FROM fcm_device_tokens WHERE is_active = 1 LIMIT 25")->fetchAll(PDO::FETCH_COLUMN);
                if (!empty($tokens)) {
                    $res = sendFcmToTokensPhp($pdo, $tokens, $title, $message, ['type' => 'test_push', 'base_type' => 'test_push'], false);
                }
            }
        }

        $stats = getFcmDeviceStatsPhp($pdo);
        $ok = (($res['status'] ?? '') === 'sent');
        jsonResponse([
            'success' => $ok,
            'message' => $ok
                ? "Firebase push sent to {$res['sent']} device(s)!"
                : (($res['status'] ?? '') === 'no_tokens'
                    ? 'Firebase credentials are valid, but no Staff/Customer mobile app has registered an FCM token yet. Sign in on the mobile app first.'
                    : ('Firebase push failed: ' . ($res['error'] ?? $res['status']))),
            'result' => $res,
            'devices' => $stats,
        ], $ok ? 200 : 400);
    }

    // GET /api/notifications
    if ($method === 'GET' && !isset($segments[0])) {
        syncDeliveryNotificationsPhp($pdo);

        $isProduction = ($role === 'production');
        $isSales = ($role === 'sales');
        $custCol = $isProduction ? '' : ', c.name AS customer_name';
        $custJoin = $isProduction ? '' : 'LEFT JOIN customers c ON c.id = o.customer_id';

        // Strict order ownership scoping for notifications:
        // - Sales sees ONLY notifications for orders created by themselves
        // - Production sees ONLY notifications for dispatched orders assigned to themselves
        $scopeSql = '';
        $scopeParams = [$userId];
        if ($isSales) {
            $scopeSql = ' AND o.sales_user_id = ?';
            $scopeParams[] = $userId;
        } elseif ($isProduction) {
            $scopeSql = ' AND o.is_dispatched = 1 AND o.assigned_production_user_id = ?';
            $scopeParams[] = $userId;
        }

        $stmt = $pdo->prepare(
            "SELECT n.id, n.order_id, n.process_s_no, n.type, n.title, n.message, n.notify_for_date, n.is_read, n.fcm_sent_at, n.fcm_status, n.created_at,
                    o.job_id, o.woodwork_category, o.wood_species, o.current_stage, o.current_stage_name,
                    o.expected_delivery_date, o.production_place, o.assigned_production_user_id
                    $custCol
             FROM notifications n
             JOIN orders o ON o.id = n.order_id
             $custJoin
             WHERE n.user_id = ?$scopeSql
             ORDER BY n.is_read ASC, n.created_at DESC
             LIMIT 80"
        );
        $stmt->execute($scopeParams);
        $rows = $stmt->fetchAll();

        foreach ($rows as &$r) {
            $r['base_type'] = getBaseNotificationTypePhp((string)($r['type'] ?? ''));
        }
        unset($r);

        $unreadStmt = $pdo->prepare(
            "SELECT COUNT(*)
             FROM notifications n
             JOIN orders o ON o.id = n.order_id
             WHERE n.user_id = ? AND n.is_read = 0$scopeSql"
        );
        $unreadStmt->execute($scopeParams);
        $unreadCount = (int)$unreadStmt->fetchColumn();

        // Incomplete orders to watch for 2-day-prior delivery reminders
        $watchOrders = [];
        if (in_array($role, ['owner', 'admin', 'sales', 'production'], true)) {
            $wSql = 'SELECT o.id, o.job_id, o.woodwork_category, o.wood_species, o.created_at, o.expected_delivery_date,
                            o.current_stage, o.current_stage_name, o.production_place, o.assigned_production_user_id,
                            DATEDIFF(o.expected_delivery_date, CURDATE()) AS days_left'
                . ($isProduction ? '' : ', c.name AS customer_name')
                . ' FROM orders o '
                . ($isProduction ? '' : 'JOIN customers c ON c.id = o.customer_id ')
                . ' WHERE o.is_dispatched = 1 AND o.current_stage < 8';
            $wParams = [];
            if ($isProduction) {
                $wSql .= ' AND o.assigned_production_user_id = ?';
                $wParams[] = $userId;
            } elseif ($isSales) {
                $wSql .= ' AND o.sales_user_id = ?';
                $wParams[] = $userId;
            }
            $wSql .= ' ORDER BY o.expected_delivery_date ASC LIMIT 100';
            $wStmt = $pdo->prepare($wSql);
            $wStmt->execute($wParams);
            $watchOrders = $wStmt->fetchAll();
        }

        $liveAlerts = getActiveProcessAlertsForUserPhp($pdo, $authUser);
        $fcmCfg = loadFirebaseConfigPhp($pdo);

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
            'firebase_configured' => !empty($fcmCfg['configured']),
            'fcm_enabled' => !empty($fcmCfg['enabled']),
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

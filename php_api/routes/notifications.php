<?php
require_once __DIR__ . '/../helpers/notifications.php';

function handleNotificationsRoutes(string $method, array $segments): void {
    $pdo = getDb();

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
            "SELECT n.id, n.order_id, n.process_s_no, n.type, n.title, n.message, n.notify_for_date, n.is_read, n.created_at,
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

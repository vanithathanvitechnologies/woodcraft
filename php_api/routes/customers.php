<?php

function handleCustomersRoutes(string $method, array $segments): void {
    $authUser = requireRoles(['admin', 'owner', 'sales']);
    $pdo = getDb();
    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

    if ($method === 'GET' && $id === null) {
        $search = trim((string)($_GET['search'] ?? ''));
        $isSales = ((string)($authUser['role'] ?? '') === 'sales');
        $params = [];
        $orderJoin = 'LEFT JOIN orders o ON o.customer_id = c.id';
        if ($isSales) {
            $orderJoin .= ' AND o.sales_user_id = ?';
            $params[] = (int)$authUser['id'];
        }
        $sql = "SELECT c.*,
                       COUNT(o.id) AS order_count,
                       COALESCE(SUM(o.total_cost), 0) AS total_spent,
                       COALESCE(SUM(o.balance_amount), 0) AS total_balance
                FROM customers c
                $orderJoin
                LEFT JOIN users cu ON cu.id = c.created_by
                WHERE 1=1";
        if ($isSales) {
            $sql .= " AND (c.created_by = ? OR o.id IS NOT NULL OR c.created_by IS NULL OR cu.role IN ('admin', 'owner'))";
            $params[] = (int)$authUser['id'];
        }
        if ($search !== '') {
            $sql .= ' AND (c.name LIKE ? OR c.mobile LIKE ? OR c.delivery_address LIKE ?)';
            $like = "%$search%";
            array_push($params, $like, $like, $like);
        }
        $sql .= ' GROUP BY c.id ORDER BY c.created_at DESC';
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['order_count'] = (int)$r['order_count'];
        }
        unset($r);
        jsonResponse(['success' => true, 'customers' => $rows]);
    }

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        $name = trim((string)($body['name'] ?? ''));
        $cleanMobile = preg_replace('/\D/', '', (string)($body['mobile'] ?? ''));
        $address = (string)($body['delivery_address'] ?? '');

        if (!$name || strlen($cleanMobile) < 10) {
            jsonResponse(['success' => false, 'message' => 'Customer name and valid 10-digit mobile number are required'], 400);
        }

        $chk = $pdo->prepare('SELECT * FROM customers WHERE mobile = ? LIMIT 1');
        $chk->execute([$cleanMobile]);
        $existing = $chk->fetch();
        if ($existing) {
            $pdo->prepare('UPDATE customers SET name = ?, delivery_address = ? WHERE id = ?')
                ->execute([$name, $address, $existing['id']]);
            $get = $pdo->prepare('SELECT * FROM customers WHERE id = ?');
            $get->execute([$existing['id']]);
            jsonResponse(['success' => true, 'customer' => $get->fetch(), 'existed' => true]);
        }

        $ins = $pdo->prepare('INSERT INTO customers (name, mobile, delivery_address, created_by) VALUES (?, ?, ?, ?)');
        $ins->execute([$name, $cleanMobile, $address, $authUser['id']]);
        $get = $pdo->prepare('SELECT * FROM customers WHERE id = ?');
        $get->execute([(int)$pdo->lastInsertId()]);
        jsonResponse(['success' => true, 'customer' => $get->fetch(), 'existed' => false], 201);
    }

    if (
        ($method === 'DELETE' && $id !== null) ||
        ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'delete')
    ) {
        requireRoles(['admin', 'owner']);
        $curStmt = $pdo->prepare('SELECT id, name FROM customers WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        $current = $curStmt->fetch();
        if (!$current) {
            jsonResponse(['success' => false, 'message' => 'Customer not found'], 404);
        }
        $cntStmt = $pdo->prepare('SELECT COUNT(*) FROM orders WHERE customer_id = ?');
        $cntStmt->execute([$id]);
        $ordCnt = (int)$cntStmt->fetchColumn();
        if ($ordCnt > 0) {
            jsonResponse([
                'success' => false,
                'message' => "Cannot delete \"{$current['name']}\" because {$ordCnt} order(s) exist for this customer.",
            ], 400);
        }
        $pdo->prepare('DELETE FROM customers WHERE id = ?')->execute([$id]);
        jsonResponse(['success' => true, 'message' => 'Customer deleted']);
    }

    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $id !== null && (($segments[1] ?? '') === '' || ($segments[1] ?? '') === 'update')) {
        $curStmt = $pdo->prepare('SELECT * FROM customers WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        if (!$curStmt->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Customer not found'], 404);
        }

        $body = getJsonBody();
        $fields = [];
        $params = [];
        if (array_key_exists('name', $body)) {
            $trimmedName = trim((string)$body['name']);
            if ($trimmedName === '') {
                jsonResponse(['success' => false, 'message' => 'Customer name cannot be empty'], 400);
            }
            $fields[] = 'name = ?';
            $params[] = $trimmedName;
        }
        if (array_key_exists('mobile', $body)) {
            $cleanMob = preg_replace('/\D/', '', (string)$body['mobile']);
            if (strlen($cleanMob) < 10) {
                jsonResponse(['success' => false, 'message' => 'Valid 10-digit mobile number is required'], 400);
            }
            $dup = $pdo->prepare('SELECT id FROM customers WHERE mobile = ? AND id <> ? LIMIT 1');
            $dup->execute([$cleanMob, $id]);
            if ($dup->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Another customer already uses this mobile number'], 409);
            }
            $fields[] = 'mobile = ?';
            $params[] = $cleanMob;
        }
        if (array_key_exists('delivery_address', $body)) {
            $fields[] = 'delivery_address = ?';
            $params[] = trim((string)$body['delivery_address']);
        }
        if (!$fields) jsonResponse(['success' => false, 'message' => 'Nothing to update'], 400);
        $params[] = $id;
        $pdo->prepare('UPDATE customers SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);
        $get = $pdo->prepare(
            'SELECT c.*, (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.id) AS order_count FROM customers c WHERE c.id = ?'
        );
        $get->execute([$id]);
        $updated = $get->fetch();
        if ($updated) {
            $updated['id'] = (int)$updated['id'];
            $updated['order_count'] = (int)$updated['order_count'];
        }
        jsonResponse(['success' => true, 'customer' => $updated]);
    }

    jsonResponse(['success' => false, 'message' => 'Customers endpoint not found'], 404);
}

<?php

function handleUsersRoutes(string $method, array $segments): void {
    $pdo = getDb();
    $id = isset($segments[0]) && is_numeric($segments[0]) ? (int)$segments[0] : null;

    if ($method === 'GET' && $id === null) {
        $role = $_GET['role'] ?? '';
        // Sales team needs active production members list when placing orders
        $allowedRoles = ($role === 'production') ? ['admin', 'owner', 'sales'] : ['admin', 'owner'];
        $authUser = requireRoles($allowedRoles);
        $search = trim((string)($_GET['search'] ?? ''));

        $sql = 'SELECT id, name, email, phone, role, is_active, created_at FROM users WHERE 1=1';
        $params = [];
        if (($authUser['role'] ?? '') === 'sales') {
            $sql .= ' AND role = "production" AND is_active = 1';
        } elseif ($role && $role !== 'all') {
            $sql .= ' AND role = ?';
            $params[] = $role;
        }
        if ($search !== '') {
            $sql .= ' AND (name LIKE ? OR email LIKE ? OR phone LIKE ?)';
            $like = "%$search%";
            array_push($params, $like, $like, $like);
        }
        $sql .= ' ORDER BY created_at DESC';
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $rows = $stmt->fetchAll();
        foreach ($rows as &$r) {
            $r['id'] = (int)$r['id'];
            $r['is_active'] = (int)$r['is_active'];
        }
        unset($r);
        jsonResponse(['success' => true, 'users' => $rows]);
    }

    $authUser = requireRoles(['admin', 'owner']);

    if ($method === 'POST' && $id === null) {
        $body = getJsonBody();
        $name = trim((string)($body['name'] ?? ''));
        $email = strtolower(trim((string)($body['email'] ?? '')));
        $phone = $body['phone'] ?? null;
        $password = (string)($body['password'] ?? '');
        $role = (string)($body['role'] ?? '');

        if (!$name || !$email || strlen(trim($password)) < 4 || !in_array($role, ['admin', 'owner', 'sales', 'production'], true)) {
            jsonResponse(['success' => false, 'message' => 'Name, email, password (min 4 chars), and valid role are required'], 400);
        }

        $chk = $pdo->prepare('SELECT id FROM users WHERE email = ?');
        $chk->execute([$email]);
        if ($chk->fetch()) {
            jsonResponse(['success' => false, 'message' => 'A user with this email already exists'], 409);
        }

        $hash = password_hash(trim($password), PASSWORD_BCRYPT);
        $ins = $pdo->prepare('INSERT INTO users (name, email, phone, password_hash, role, is_active) VALUES (?, ?, ?, ?, ?, 1)');
        $ins->execute([$name, $email, $phone, $hash, $role]);
        $newId = (int)$pdo->lastInsertId();

        $get = $pdo->prepare('SELECT id, name, email, phone, role, is_active, created_at FROM users WHERE id = ?');
        $get->execute([$newId]);
        $created = $get->fetch();
        if ($created) {
            $created['id'] = (int)$created['id'];
            $created['is_active'] = (int)$created['is_active'];
        }
        jsonResponse(['success' => true, 'user' => $created], 201);
    }

    if (
        ($method === 'DELETE' && $id !== null) ||
        ($method === 'POST' && $id !== null && ($segments[1] ?? '') === 'delete')
    ) {
        if ($id === (int)$authUser['id']) {
            jsonResponse(['success' => false, 'message' => 'Cannot delete your own account'], 400);
        }
        $curStmt = $pdo->prepare('SELECT id, role FROM users WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        $target = $curStmt->fetch();
        if (!$target) {
            jsonResponse(['success' => false, 'message' => 'Staff account not found'], 404);
        }
        if (($target['role'] ?? '') === 'admin') {
            $adminCnt = (int)$pdo->query("SELECT COUNT(*) FROM users WHERE role = 'admin' AND is_active = 1")->fetchColumn();
            if ($adminCnt <= 1) {
                jsonResponse(['success' => false, 'message' => 'Cannot delete the last active Admin account'], 400);
            }
        }
        $pdo->prepare('DELETE FROM users WHERE id = ?')->execute([$id]);
        jsonResponse(['success' => true, 'message' => 'User deleted']);
    }

    if (in_array($method, ['PUT', 'POST', 'PATCH'], true) && $id !== null && (($segments[1] ?? '') === '' || ($segments[1] ?? '') === 'update')) {
        $curStmt = $pdo->prepare('SELECT * FROM users WHERE id = ? LIMIT 1');
        $curStmt->execute([$id]);
        $current = $curStmt->fetch();
        if (!$current) {
            jsonResponse(['success' => false, 'message' => 'Staff account not found'], 404);
        }

        $body = getJsonBody();
        $fields = [];
        $params = [];

        if (array_key_exists('name', $body)) {
            $trimmedName = trim((string)$body['name']);
            if ($trimmedName === '') {
                jsonResponse(['success' => false, 'message' => 'Staff name cannot be empty'], 400);
            }
            $fields[] = 'name = ?';
            $params[] = $trimmedName;
        }
        if (array_key_exists('email', $body) && trim((string)$body['email']) !== '') {
            $newEmail = strtolower(trim((string)$body['email']));
            if (!filter_var($newEmail, FILTER_VALIDATE_EMAIL)) {
                jsonResponse(['success' => false, 'message' => 'Invalid email format'], 400);
            }
            $dup = $pdo->prepare('SELECT id FROM users WHERE email = ? AND id <> ? LIMIT 1');
            $dup->execute([$newEmail, $id]);
            if ($dup->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Another staff account already uses this email'], 409);
            }
            $fields[] = 'email = ?';
            $params[] = $newEmail;
        }
        if (array_key_exists('phone', $body)) {
            $fields[] = 'phone = ?';
            $params[] = $body['phone'] !== null ? trim((string)$body['phone']) : null;
        }
        if (isset($body['role']) && in_array($body['role'], ['admin', 'owner', 'sales', 'production'], true)) {
            $fields[] = 'role = ?';
            $params[] = $body['role'];
        }
        if (array_key_exists('is_active', $body)) {
            $nextActive = !empty($body['is_active']) ? 1 : 0;
            if ($id === (int)$authUser['id'] && $nextActive === 0) {
                jsonResponse(['success' => false, 'message' => 'Cannot disable your own active account'], 400);
            }
            $fields[] = 'is_active = ?';
            $params[] = $nextActive;
        }
        if (array_key_exists('password', $body) && trim((string)$body['password']) !== '') {
            $newPwd = trim((string)$body['password']);
            if (strlen($newPwd) < 4) {
                jsonResponse(['success' => false, 'message' => 'Password must be at least 4 characters'], 400);
            }
            $fields[] = 'password_hash = ?';
            $params[] = password_hash($newPwd, PASSWORD_BCRYPT);
        }

        if (!$fields) jsonResponse(['success' => false, 'message' => 'No fields to update'], 400);
        $params[] = $id;
        $pdo->prepare('UPDATE users SET ' . implode(', ', $fields) . ' WHERE id = ?')->execute($params);

        $get = $pdo->prepare('SELECT id, name, email, phone, role, is_active, created_at FROM users WHERE id = ?');
        $get->execute([$id]);
        $updated = $get->fetch();
        if ($updated) {
            $updated['id'] = (int)$updated['id'];
            $updated['is_active'] = (int)$updated['is_active'];
        }
        jsonResponse(['success' => true, 'user' => $updated]);
    }

    jsonResponse(['success' => false, 'message' => 'Users endpoint not found'], 404);
}

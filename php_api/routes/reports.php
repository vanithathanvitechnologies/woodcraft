<?php
require_once __DIR__ . '/../helpers/process_steps.php';
require_once __DIR__ . '/../helpers/excel_export.php';
require_once __DIR__ . '/orders.php';

function normalizeIsoDateQueryPhp(?string $raw): ?string {
    $s = trim((string)$raw);
    if ($s === '') return null;
    if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $s)) {
        return $s;
    }
    return null;
}

function fetchReportOrdersPhp(PDO $pdo, array $authUser, array $query): array {
    $role = (string)($authUser['role'] ?? '');
    $isWorkshop = ($role === 'production');

    $dateField = ($query['date_field'] ?? 'created_at') === 'expected_delivery_date'
        ? 'expected_delivery_date'
        : 'created_at';
    $fromDate = normalizeIsoDateQueryPhp($query['from_date'] ?? null);
    $toDate = normalizeIsoDateQueryPhp($query['to_date'] ?? null);
    $filter = trim((string)($query['filter'] ?? 'all'));
    $search = trim((string)($query['search'] ?? ''));

    $cols = $isWorkshop
        ? 'o.id, o.job_id, o.branch_id, o.branch_name, o.woodwork_category, o.wood_species,
           o.leaf_type, o.width_inches, o.height_inches, o.quantity, COALESCE(o.job_count, 1) AS job_count,
           o.expected_delivery_date, COALESCE(o.delivery_status, "pending") AS delivery_status,
           COALESCE(o.delivered_qty, 0) AS delivered_qty, o.delivery_notes,
           o.current_stage, o.current_stage_name, o.priority,
           o.has_blocker, o.production_place, o.created_at, o.updated_at,
           COALESCE(pu.name, "Unassigned") AS assigned_production_user_name,
           (SELECT COUNT(*) FROM order_process_steps s WHERE s.order_id = o.id AND s.s_no >= 6 AND s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-") AS process_done_count'
        : 'o.id, o.job_id, o.branch_id, o.branch_name, o.woodwork_category, o.wood_species,
           o.leaf_type, o.width_inches, o.height_inches, o.quantity, COALESCE(o.job_count, 1) AS job_count,
           o.expected_delivery_date, COALESCE(o.delivery_status, "pending") AS delivery_status,
           COALESCE(o.delivered_qty, 0) AS delivered_qty, o.delivery_notes,
           o.current_stage, o.current_stage_name, o.priority,
           o.has_blocker, o.production_place, o.total_cost, o.advance_amount, o.balance_amount,
           o.created_at, o.updated_at,
           c.name AS customer_name, c.mobile AS customer_mobile,
           COALESCE(pu.name, "Unassigned") AS assigned_production_user_name,
           (SELECT COUNT(*) FROM order_process_steps s WHERE s.order_id = o.id AND s.s_no >= 6 AND s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-") AS process_done_count';

    $sql = "SELECT $cols FROM orders o ";
    if (!$isWorkshop) {
        $sql .= 'JOIN customers c ON c.id = o.customer_id ';
    }
    $sql .= 'LEFT JOIN users pu ON pu.id = o.assigned_production_user_id WHERE 1=1 ';
    $params = [];

    if ($isWorkshop) {
        $sql .= ' AND o.is_dispatched = 1 AND o.assigned_production_user_id = ?';
        $params[] = (int)$authUser['id'];
    }

    if ($fromDate !== null) {
        $expr = $dateField === 'expected_delivery_date' ? 'o.expected_delivery_date' : 'DATE(o.created_at)';
        $sql .= " AND $expr >= ?";
        $params[] = $fromDate;
    }
    if ($toDate !== null) {
        $expr = $dateField === 'expected_delivery_date' ? 'o.expected_delivery_date' : 'DATE(o.created_at)';
        $sql .= " AND $expr <= ?";
        $params[] = $toDate;
    }

    if ($filter === 'new') {
        $sql .= ' AND o.current_stage = 1';
    } elseif ($filter === 'pending' || $filter === 'in_progress') {
        $sql .= ' AND o.current_stage < 8';
    } elseif ($filter === 'completed') {
        $sql .= ' AND o.current_stage = 8';
    } elseif ($filter === 'blocked') {
        $sql .= ' AND o.has_blocker = 1';
    }

    $deliveryFilter = trim((string)($query['delivery_status'] ?? 'all'));
    if (in_array($deliveryFilter, ['pending', 'half_delivery', 'full_delivery'], true)) {
        $sql .= ' AND COALESCE(o.delivery_status, "pending") = ?';
        $params[] = $deliveryFilter;
    }

    $paymentFilter = trim((string)($query['payment_status'] ?? 'all'));

    if ($search !== '') {
        $like = "%$search%";
        if ($isWorkshop) {
            $sql .= ' AND (o.job_id LIKE ? OR o.branch_name LIKE ? OR o.woodwork_category LIKE ? OR o.wood_species LIKE ? OR o.production_place LIKE ?)';
            array_push($params, $like, $like, $like, $like, $like);
        } else {
            $sql .= ' AND (o.job_id LIKE ? OR o.branch_name LIKE ? OR c.name LIKE ? OR c.mobile LIKE ? OR o.woodwork_category LIKE ? OR o.wood_species LIKE ? OR pu.name LIKE ?)';
            array_push($params, $like, $like, $like, $like, $like, $like, $like);
        }
    }

    $sql .= ' ORDER BY o.created_at DESC, o.id DESC';
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $rows = $stmt->fetchAll();

    $ids = array_column($rows, 'id');
    $alertMap = getOrderRedAlertMapPhp($pdo, $ids);
    $jobsMap = function_exists('getOrderJobsMapPhp') ? getOrderJobsMapPhp($pdo, $ids, $isWorkshop) : [];

    $out = [];
    foreach ($rows as $r) {
        $oid = (int)$r['id'];
        $r['jobs'] = !empty($jobsMap[$oid]) ? $jobsMap[$oid] : [[
            'id' => null,
            'order_id' => $oid,
            'job_index' => 1,
            'job_code' => (string)($r['job_id'] ?? ''),
            'woodwork_category' => (string)($r['woodwork_category'] ?? 'Door'),
            'width_inches' => $r['width_inches'] ?? 36,
            'height_inches' => $r['height_inches'] ?? 84,
            'frame_section' => '5 x 3 inch',
            'door_thickness' => '1.75 inch (45mm)',
            'leaf_type' => (string)($r['leaf_type'] ?? 'Single Leaf'),
            'wood_species' => (string)($r['wood_species'] ?? 'Burma Teak'),
            'polish_shade' => 'Natural Teak Matte',
            'quantity' => (int)($r['quantity'] ?? 1),
        ]];
        $r['job_count'] = count($r['jobs']);
        $r['process_total_steps'] = $r['job_count'] * count(TRACKABLE_PROCESS_STEPS);
        $am = $alertMap[$oid] ?? null;
        $r['process_planned_count'] = $am ? $am['process_planned_count'] : 0;
        $r['red_alert_count'] = $am ? $am['red_alert_count'] : 0;
        $r['due_today_count'] = $am ? $am['due_today_count'] : 0;
        if ($filter === 'red_alert' && (int)$r['red_alert_count'] <= 0) {
            continue;
        }
        $r['order_date'] = substr((string)($r['created_at'] ?? ''), 0, 10);

        if (!$isWorkshop) {
            $tot = (float)($r['total_cost'] ?? 0);
            $adv = (float)($r['advance_amount'] ?? 0);
            $bal = max(0.0, $tot - $adv);
            $r['balance_amount'] = $bal;
            if ($tot > 0 && $bal <= 0.01) {
                $pStatus = 'full_payment';
            } elseif ($tot > 0 && $adv > 0 && $bal > 0.01) {
                $pStatus = 'half_payment';
            } else {
                $pStatus = 'unpaid';
            }
            $r['payment_status'] = $pStatus;
            if (in_array($paymentFilter, ['half_payment', 'full_payment', 'unpaid'], true) && $pStatus !== $paymentFilter) {
                continue;
            }
        }

        $jobStrings = [];
        foreach ($r['jobs'] as $idx => $ji) {
            $n = $idx + 1;
            $jobStrings[] = "Job $n: {$ji['woodwork_category']} ({$ji['width_inches']}x{$ji['height_inches']}, Qty {$ji['quantity']})";
        }
        $r['jobs_summary'] = implode(' | ', $jobStrings);
        $out[] = $r;
    }
    return $out;
}

function buildReportExportTablePhp(array $orders, bool $isWorkshop, string $exportType = 'orders'): array {
    if ($exportType === 'jobs') {
        $headers = $isWorkshop
            ? ['Order ID', 'Job #', 'Branch', 'Category', 'Wood Species', 'Width (in)', 'Height (in)', 'Frame', 'Thickness', 'Leaf', 'Polish', 'Qty', 'Order Date', 'Delivery Date', 'Delivery Status', 'Stage']
            : ['Order ID', 'Job #', 'Branch', 'Customer', 'Mobile', 'Category', 'Wood Species', 'Width (in)', 'Height (in)', 'Frame', 'Thickness', 'Leaf', 'Polish', 'Qty', 'Order Date', 'Delivery Date', 'Delivery Status', 'Payment Status', 'Stage'];
        $rows = [];
        foreach ($orders as $o) {
            foreach (($o['jobs'] ?? []) as $idx => $j) {
                $delLabel = ($o['delivery_status'] ?? 'pending') === 'full_delivery'
                    ? 'Full Delivery'
                    : (($o['delivery_status'] ?? 'pending') === 'half_delivery' ? 'Half Delivery' : 'Pending');
                if ($isWorkshop) {
                    $rows[] = [
                        (string)($o['job_id'] ?? ''),
                        (int)($j['job_index'] ?? ($idx + 1)),
                        (string)($o['branch_name'] ?? 'Main Branch'),
                        (string)($j['woodwork_category'] ?? ''),
                        (string)($j['wood_species'] ?? ''),
                        (float)($j['width_inches'] ?? 0),
                        (float)($j['height_inches'] ?? 0),
                        (string)($j['frame_section'] ?? ''),
                        (string)($j['door_thickness'] ?? ''),
                        (string)($j['leaf_type'] ?? ''),
                        (string)($j['polish_shade'] ?? ''),
                        (int)($j['quantity'] ?? 1),
                        (string)($o['order_date'] ?? ''),
                        (string)($o['expected_delivery_date'] ?? ''),
                        $delLabel,
                        (string)($o['current_stage_name'] ?? ''),
                    ];
                } else {
                    $payLabel = ($o['payment_status'] ?? 'unpaid') === 'full_payment'
                        ? 'Full Payment'
                        : (($o['payment_status'] ?? 'unpaid') === 'half_payment' ? 'Half Payment' : 'Unpaid');
                    $rows[] = [
                        (string)($o['job_id'] ?? ''),
                        (int)($j['job_index'] ?? ($idx + 1)),
                        (string)($o['branch_name'] ?? 'Main Branch'),
                        (string)($o['customer_name'] ?? ''),
                        (string)($o['customer_mobile'] ?? ''),
                        (string)($j['woodwork_category'] ?? ''),
                        (string)($j['wood_species'] ?? ''),
                        (float)($j['width_inches'] ?? 0),
                        (float)($j['height_inches'] ?? 0),
                        (string)($j['frame_section'] ?? ''),
                        (string)($j['door_thickness'] ?? ''),
                        (string)($j['leaf_type'] ?? ''),
                        (string)($j['polish_shade'] ?? ''),
                        (int)($j['quantity'] ?? 1),
                        (string)($o['order_date'] ?? ''),
                        (string)($o['expected_delivery_date'] ?? ''),
                        $delLabel,
                        $payLabel,
                        (string)($o['current_stage_name'] ?? ''),
                    ];
                }
            }
        }
        return [$headers, $rows];
    }

    if ($isWorkshop) {
        $headers = [
            'Order / Job ID', 'Branch', 'Order Date', 'Delivery Date', 'Delivery Status', 'Jobs Count',
            'Job Breakdown', 'Wood Species', 'Total Qty', 'Dates Set', 'Done Steps',
            'Red Alerts', 'Production Stage', 'Priority', 'Production Place',
        ];
        $rows = [];
        foreach ($orders as $o) {
            $delLabel = ($o['delivery_status'] ?? 'pending') === 'full_delivery'
                ? 'Full Delivery'
                : (($o['delivery_status'] ?? 'pending') === 'half_delivery' ? 'Half Delivery' : 'Pending');
            $rows[] = [
                (string)($o['job_id'] ?? ''),
                (string)($o['branch_name'] ?? 'Main Branch'),
                (string)($o['order_date'] ?? ''),
                (string)($o['expected_delivery_date'] ?? ''),
                $delLabel,
                (int)($o['job_count'] ?? 1),
                (string)($o['jobs_summary'] ?? ''),
                (string)($o['wood_species'] ?? ''),
                (int)($o['quantity'] ?? 1),
                (int)($o['process_planned_count'] ?? 0),
                ((int)($o['process_done_count'] ?? 0)) . ' / ' . ((int)($o['process_total_steps'] ?? 31)),
                (int)($o['red_alert_count'] ?? 0),
                (string)($o['current_stage_name'] ?? ''),
                (string)($o['priority'] ?? 'Normal'),
                (string)($o['production_place'] ?? ''),
            ];
        }
        return [$headers, $rows];
    }

    $headers = [
        'Job ID', 'Branch', 'Order Date', 'Customer Name', 'Mobile', 'Category',
        'Wood Species', 'Jobs Count', 'Job Breakdown', 'Total Qty',
        'Production Member', 'Production Place', 'Delivery Date', 'Delivery Status',
        'Payment Status', 'Dates Set', 'Done Steps', 'Red Alerts', 'Production Stage', 'Priority',
    ];
    $rows = [];
    foreach ($orders as $o) {
        $delLabel = ($o['delivery_status'] ?? 'pending') === 'full_delivery'
            ? 'Full Delivery'
            : (($o['delivery_status'] ?? 'pending') === 'half_delivery' ? 'Half Delivery' : 'Pending');
        $payLabel = ($o['payment_status'] ?? 'unpaid') === 'full_payment'
            ? 'Full Payment'
            : (($o['payment_status'] ?? 'unpaid') === 'half_payment' ? 'Half Payment' : 'Unpaid');
        $rows[] = [
            (string)($o['job_id'] ?? ''),
            (string)($o['branch_name'] ?? 'Main Branch'),
            (string)($o['order_date'] ?? ''),
            (string)($o['customer_name'] ?? ''),
            (string)($o['customer_mobile'] ?? ''),
            (string)($o['woodwork_category'] ?? ''),
            (string)($o['wood_species'] ?? ''),
            (int)($o['job_count'] ?? 1),
            (string)($o['jobs_summary'] ?? ''),
            (int)($o['quantity'] ?? 1),
            (string)($o['assigned_production_user_name'] ?? 'Unassigned'),
            (string)($o['production_place'] ?? ''),
            (string)($o['expected_delivery_date'] ?? ''),
            $delLabel,
            $payLabel,
            (int)($o['process_planned_count'] ?? 0),
            ((int)($o['process_done_count'] ?? 0)) . ' / ' . ((int)($o['process_total_steps'] ?? 31)),
            (int)($o['red_alert_count'] ?? 0),
            (string)($o['current_stage_name'] ?? ''),
            (string)($o['priority'] ?? 'Normal'),
        ];
    }
    return [$headers, $rows];
}

function handleReportsRoutes(string $method, array $segments): void {
    $authUser = requireRoles(['admin', 'owner', 'production']);
    $pdo = getDb();
    $isWorkshop = ((string)($authUser['role'] ?? '')) === 'production';

    // GET /api/reports/orders — Date-wise filterable orders table + flattened jobs_list + payment_summary
    if ($method === 'GET' && ($segments[0] ?? '') === 'orders') {
        $orders = fetchReportOrdersPhp($pdo, $authUser, $_GET);
        $jobsList = [];
        $deliverySummary = ['pending' => 0, 'half_delivery' => 0, 'full_delivery' => 0];
        $paymentSummary = [
            'half_payment_count' => 0,
            'half_payment_total' => 0.0,
            'half_payment_paid' => 0.0,
            'half_payment_balance' => 0.0,
            'full_payment_count' => 0,
            'full_payment_total' => 0.0,
            'unpaid_count' => 0,
        ];

        foreach ($orders as $o) {
            $ds = $o['delivery_status'] ?? 'pending';
            if (isset($deliverySummary[$ds])) {
                $deliverySummary[$ds]++;
            }
            if (!$isWorkshop) {
                $ps = $o['payment_status'] ?? 'unpaid';
                $tot = (float)($o['total_cost'] ?? 0);
                $adv = (float)($o['advance_amount'] ?? 0);
                $bal = (float)($o['balance_amount'] ?? 0);
                if ($ps === 'half_payment') {
                    $paymentSummary['half_payment_count']++;
                    $paymentSummary['half_payment_total'] += $tot;
                    $paymentSummary['half_payment_paid'] += $adv;
                    $paymentSummary['half_payment_balance'] += $bal;
                } elseif ($ps === 'full_payment') {
                    $paymentSummary['full_payment_count']++;
                    $paymentSummary['full_payment_total'] += $tot;
                } else {
                    $paymentSummary['unpaid_count']++;
                }
            }
            foreach (($o['jobs'] ?? []) as $idx => $j) {
                $item = [
                    'order_id' => (int)$o['id'],
                    'job_id' => $o['job_id'],
                    'branch_name' => $o['branch_name'] ?? 'Main Branch',
                    'job_index' => (int)($j['job_index'] ?? ($idx + 1)),
                    'job_code' => $j['job_code'] ?? $o['job_id'],
                    'woodwork_category' => $j['woodwork_category'] ?? '',
                    'wood_species' => $j['wood_species'] ?? '',
                    'width_inches' => $j['width_inches'] ?? 0,
                    'height_inches' => $j['height_inches'] ?? 0,
                    'frame_section' => $j['frame_section'] ?? '',
                    'door_thickness' => $j['door_thickness'] ?? '',
                    'leaf_type' => $j['leaf_type'] ?? '',
                    'polish_shade' => $j['polish_shade'] ?? '',
                    'quantity' => (int)($j['quantity'] ?? 1),
                    'order_date' => $o['order_date'],
                    'expected_delivery_date' => $o['expected_delivery_date'],
                    'delivery_status' => $ds,
                    'current_stage' => $o['current_stage'],
                    'current_stage_name' => $o['current_stage_name'],
                ];
                if (!$isWorkshop) {
                    $item['customer_name'] = $o['customer_name'] ?? '';
                    $item['customer_mobile'] = $o['customer_mobile'] ?? '';
                    $item['payment_status'] = $o['payment_status'] ?? 'unpaid';
                }
                $jobsList[] = $item;
            }
        }

        $resp = [
            'success' => true,
            'total' => count($orders),
            'orders' => $orders,
            'jobs_list' => $jobsList,
            'delivery_summary' => $deliverySummary,
        ];
        if (!$isWorkshop) {
            $resp['payment_summary'] = $paymentSummary;
        }
        jsonResponse($resp);
    }

    // GET /api/reports/export/excel (or xlsx) — Genuine OOXML .xlsx workbook with Date-wise filter
    if ($method === 'GET' && ($segments[0] ?? '') === 'export' && in_array($segments[1] ?? '', ['excel', 'xlsx'], true)) {
        $exportType = ($_GET['export_type'] ?? 'orders') === 'jobs' ? 'jobs' : 'orders';
        $orders = fetchReportOrdersPhp($pdo, $authUser, $_GET);
        [$headers, $rows] = buildReportExportTablePhp($orders, $isWorkshop, $exportType);
        $sheetTitle = $exportType === 'jobs' ? 'WoodCraft Jobs Report' : 'WoodCraft Orders Report';
        $xlsxBytes = buildSimpleXlsxPhp($sheetTitle, $headers, $rows);

        $dateSuffix = date('Y-m-d');
        $fnamePrefix = $exportType === 'jobs' ? 'woodcraft-jobs-report' : 'woodcraft-orders-report';
        header('Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        header("Content-Disposition: attachment; filename=\"$fnamePrefix-$dateSuffix.xlsx\"");
        header('Content-Length: ' . strlen($xlsxBytes));
        echo $xlsxBytes;
        exit;
    }

    // GET /api/reports/export/csv
    if ($method === 'GET' && ($segments[0] ?? '') === 'export' && ($segments[1] ?? '') === 'csv') {
        $exportType = ($_GET['export_type'] ?? 'orders') === 'jobs' ? 'jobs' : 'orders';
        $orders = fetchReportOrdersPhp($pdo, $authUser, $_GET);
        [$headers, $rows] = buildReportExportTablePhp($orders, $isWorkshop, $exportType);

        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="wooden-door-orders-report.csv"');
        $out = fopen('php://output', 'w');
        fwrite($out, "\xEF\xBB\xBF");
        fputcsv($out, $headers);
        foreach ($rows as $r) {
            fputcsv($out, $r);
        }
        fclose($out);
        exit;
    }

    requireRoles(['admin', 'owner']);

    // GET /api/reports/summary
    if ($method === 'GET' && ($segments[0] ?? '') === 'summary') {
        $kpis = $pdo->query('
            SELECT
              COUNT(*) AS total_orders,
              SUM(CASE WHEN current_stage = 8 THEN 1 ELSE 0 END) AS completed_orders,
              SUM(CASE WHEN current_stage < 8 THEN 1 ELSE 0 END) AS active_orders,
              SUM(CASE WHEN current_stage < 8 THEN 1 ELSE 0 END) AS pending_orders,
              SUM(CASE WHEN current_stage < 8 AND expected_delivery_date <= CURDATE() THEN 1 ELSE 0 END) AS delayed_orders,
              SUM(CASE WHEN current_stage < 8 AND expected_delivery_date <= CURDATE() THEN 1 ELSE 0 END) AS delivery_reached_incomplete_orders,
              SUM(CASE WHEN current_stage < 8 AND expected_delivery_date > CURDATE() AND DATEDIFF(expected_delivery_date, CURDATE()) <= 2 THEN 1 ELSE 0 END) AS due_soon_orders,
              SUM(CASE WHEN has_blocker = 1 THEN 1 ELSE 0 END) AS blocked_orders
            FROM orders
        ')->fetch();

        $counts = $pdo->query('
            SELECT
              (SELECT COUNT(*) FROM customers) AS total_customers,
              (SELECT COUNT(*) FROM users WHERE is_active = 1) AS active_staff,
              (SELECT COUNT(*) FROM design_catalog WHERE is_archived = 0) AS active_designs
        ')->fetch();

        $byStage = $pdo->query('
            SELECT current_stage AS stage_number, current_stage_name AS stage_name, COUNT(*) AS count
            FROM orders
            GROUP BY current_stage, current_stage_name
            ORDER BY current_stage ASC
        ')->fetchAll();

        $byWood = $pdo->query('
            SELECT wood_species, COUNT(*) AS order_count,
                   SUM(CASE WHEN current_stage < 8 THEN 1 ELSE 0 END) AS pending_count,
                   SUM(CASE WHEN current_stage = 8 THEN 1 ELSE 0 END) AS completed_count
            FROM orders
            GROUP BY wood_species
            ORDER BY order_count DESC
        ')->fetchAll();

        $byCategory = $pdo->query('
            SELECT woodwork_category, COUNT(*) AS order_count,
                   SUM(CASE WHEN current_stage < 8 THEN 1 ELSE 0 END) AS pending_count,
                   SUM(CASE WHEN current_stage = 8 THEN 1 ELSE 0 END) AS completed_count
            FROM orders
            GROUP BY woodwork_category
            ORDER BY order_count DESC
        ')->fetchAll();

        $bySales = $pdo->query('
            SELECT COALESCE(u.name, "Unassigned") AS sales_name,
                   COUNT(o.id) AS order_count,
                   SUM(CASE WHEN o.current_stage < 8 THEN 1 ELSE 0 END) AS pending_count,
                   SUM(CASE WHEN o.current_stage = 8 THEN 1 ELSE 0 END) AS completed_count
            FROM orders o
            LEFT JOIN users u ON u.id = o.sales_user_id
            GROUP BY o.sales_user_id, u.name
            ORDER BY order_count DESC
        ')->fetchAll();

        jsonResponse([
            'success' => true,
            'kpis' => array_merge($kpis ?: [], $counts ?: []),
            'by_stage' => $byStage,
            'by_wood' => $byWood,
            'by_category' => $byCategory,
            'by_salesperson' => $bySales,
        ]);
    }

    jsonResponse(['success' => false, 'message' => 'Reports endpoint not found'], 404);
}

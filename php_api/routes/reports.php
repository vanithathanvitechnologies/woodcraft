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

function formatReadymadeShortDatePhp(?string $raw): string {
    $s = trim((string)$raw);
    if ($s === '') return '';
    if (preg_match('/^(\d{4})-(\d{2})-(\d{2})/', $s, $m)) {
        return $m[3] . '.' . $m[2] . '.' . substr($m[1], 2, 2);
    }
    $ts = @strtotime($s);
    if ($ts !== false) {
        return date('d.m.y', $ts);
    }
    return $s;
}

function fetchReadymadeReportPhp(PDO $pdo, array $query): array {
    ensureAppSchemaPhp($pdo);
    $today = date('Y-m-d');

    $dateField = ($query['date_field'] ?? 'order_date') === 'expected_delivery_date'
        ? 'expected_delivery_date'
        : 'order_date';
    $fromDate = normalizeIsoDateQueryPhp($query['from_date'] ?? null);
    $toDate = normalizeIsoDateQueryPhp($query['to_date'] ?? null);
    $inchargeFilter = trim((string)($query['incharge_name'] ?? 'all'));
    $branchIdFilter = trim((string)($query['branch_id'] ?? 'all'));
    $branchNameFilter = trim((string)($query['branch_name'] ?? 'all'));
    $holdFilter = strtolower(trim((string)($query['hold_status'] ?? 'all')));
    $deliveryFilter = strtolower(trim((string)($query['delivery_status'] ?? 'all')));
    $stageFilter = strtolower(trim((string)($query['stage'] ?? 'all')));
    $categoryFilter = trim((string)($query['category'] ?? 'all'));
    $woodFilter = trim((string)($query['wood_species'] ?? 'all'));
    $priorityFilter = trim((string)($query['priority'] ?? 'all'));
    $paymentFilter = strtolower(trim((string)($query['payment_status'] ?? 'all')));
    $highlightOnly = in_array(strtolower(trim((string)($query['highlight_only'] ?? ''))), ['1', 'true', 'yes'], true);
    $missingOnly = in_array(strtolower(trim((string)($query['missing_only'] ?? ''))), ['1', 'true', 'yes'], true);
    $blockerOnly = in_array(strtolower(trim((string)($query['has_blocker'] ?? ''))), ['1', 'true', 'yes'], true);
    $redAlertOnly = in_array(strtolower(trim((string)($query['red_alert_only'] ?? ''))), ['1', 'true', 'yes'], true);
    $search = trim((string)($query['search'] ?? ''));
    $sortBy = strtolower(trim((string)($query['sort_by'] ?? 'incharge')));

    $sql = 'SELECT o.id, o.job_id, o.branch_id, o.branch_name, o.incharge_name,
                   o.report_order_no, o.report_order_date,
                   o.woodwork_category, o.wood_species, o.leaf_type, o.quantity,
                   COALESCE(o.job_count, 1) AS job_count,
                   o.expected_delivery_date, COALESCE(o.delivery_status, "pending") AS delivery_status,
                   COALESCE(o.delivered_qty, 0) AS delivered_qty, o.delivery_notes,
                   COALESCE(o.delivery_hold_status, "none") AS delivery_hold_status,
                   o.process_details_note, COALESCE(o.process_details_highlight, 0) AS process_details_highlight,
                   o.current_stage, o.current_stage_name, o.priority,
                   o.has_blocker, o.blocker_note, o.production_place,
                   o.total_cost, o.advance_amount, o.balance_amount,
                   o.custom_fields_json, o.created_at, o.updated_at,
                   c.name AS customer_name, c.mobile AS customer_mobile, c.delivery_address AS customer_address,
                   u.name AS sales_user_name,
                   pu.name AS assigned_production_user_name,
                   (SELECT CONCAT(s.process_name, IF(s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-", CONCAT(" ", s.actual_date), ""))
                    FROM order_process_steps s
                    WHERE s.order_id = o.id AND s.s_no >= 6
                      AND ((s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-")
                           OR (s.planning_date IS NOT NULL AND TRIM(s.planning_date) != "" AND TRIM(s.planning_date) != "-"))
                    ORDER BY (CASE WHEN s.actual_date IS NOT NULL AND TRIM(s.actual_date) != "" AND TRIM(s.actual_date) != "-" THEN 1 ELSE 0 END) DESC,
                             s.updated_at DESC, s.s_no DESC
                    LIMIT 1) AS latest_process_label
            FROM orders o
            JOIN customers c ON c.id = o.customer_id
            LEFT JOIN users u ON u.id = o.sales_user_id
            LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
            ORDER BY o.created_at DESC, o.id DESC';

    $allRaw = $pdo->query($sql)->fetchAll();
    $orderIds = array_column($allRaw, 'id');
    $alertMap = getOrderRedAlertMapPhp($pdo, $orderIds);

    $inchargeOptions = [];
    $branchOptions = [];
    $categoryOptions = [];
    $woodOptions = [];
    $priorityOptions = [];

    $rows = [];
    $summary = [
        'total_orders' => 0,
        'hold_count' => 0,
        'today_delivery_count' => 0,
        'half_delivery_count' => 0,
        'highlighted_count' => 0,
        'missing_details_count' => 0,
        'overdue_count' => 0,
    ];

    foreach ($allRaw as $r) {
        $oid = (int)$r['id'];
        $rawIncharge = trim((string)($r['incharge_name'] ?? ''));
        $fallbackIncharge = trim((string)($r['assigned_production_user_name'] ?? '')) ?: trim((string)($r['sales_user_name'] ?? ''));
        $displayIncharge = strtoupper($rawIncharge !== '' ? $rawIncharge : $fallbackIncharge);

        $displayBranch = strtoupper(trim((string)($r['branch_name'] ?? '')));

        $paperOrderNo = '';
        foreach (parseJsonField($r['custom_fields_json'] ?? null, []) as $cf) {
            if (is_array($cf) && (string)($cf['field_key'] ?? '') === 'paper_order_no') {
                $paperOrderNo = trim((string)($cf['value'] ?? ''));
                break;
            }
        }
        $rawOrderNo = trim((string)($r['report_order_no'] ?? ''));
        $displayOrderNo = $rawOrderNo !== ''
            ? strtoupper($rawOrderNo)
            : ($paperOrderNo !== '' ? strtoupper($paperOrderNo) : (string)($r['job_id'] ?? ''));

        $custName = strtoupper(trim((string)($r['customer_name'] ?? '')));
        $custMob = trim((string)($r['customer_mobile'] ?? ''));
        $displayCustomer = trim($custName . ($custMob !== '' ? ' ' . $custMob : ''));

        $orderDateIso = !empty($r['report_order_date'])
            ? substr((string)$r['report_order_date'], 0, 10)
            : substr((string)($r['created_at'] ?? ''), 0, 10);
        $displayOrderDate = formatReadymadeShortDatePhp($orderDateIso);

        $delDateIso = substr((string)($r['expected_delivery_date'] ?? ''), 0, 10);
        $delShort = formatReadymadeShortDatePhp($delDateIso);
        $holdStatus = strtolower(trim((string)($r['delivery_hold_status'] ?? 'none')));
        if ($holdStatus === 'none' && !empty($r['has_blocker'])) {
            $holdStatus = 'date_hold';
        }
        if ($holdStatus === 'hold_only') {
            $displayDeliveryDate = 'HOLD';
        } elseif ($holdStatus === 'date_hold') {
            $displayDeliveryDate = trim(($delShort !== '' ? $delShort . ' ' : '') . 'HOLD');
        } else {
            $displayDeliveryDate = $delShort;
        }

        $rawProcessDetails = trim((string)($r['process_details_note'] ?? ''));
        if ($rawProcessDetails !== '') {
            $displayProcessDetails = strtoupper($rawProcessDetails);
        } else {
            $parts = [];
            $ds = strtolower((string)($r['delivery_status'] ?? 'pending'));
            if ($ds === 'half_delivery') {
                $parts[] = 'HALF DELIVERY';
            } elseif ($ds === 'full_delivery') {
                $parts[] = 'FULL DELIVERY';
            } elseif ($delDateIso === $today && (int)$r['current_stage'] < 8) {
                $parts[] = 'TODAY DELIVERY';
            }
            $latestProc = trim((string)($r['latest_process_label'] ?? ''));
            if ($latestProc !== '') {
                $parts[] = strtoupper($latestProc);
            } elseif ((string)($r['current_stage_name'] ?? '') !== '') {
                $parts[] = strtoupper((string)$r['current_stage_name']);
            }
            if (!empty($r['has_blocker']) && !empty($r['blocker_note'])) {
                $parts[] = 'HOLD: ' . strtoupper(trim((string)$r['blocker_note']));
            }
            $displayProcessDetails = implode(' , ', array_values(array_unique(array_filter($parts))));
        }

        $isHighlighted = !empty($r['process_details_highlight']);
        $isHold = ($holdStatus === 'date_hold' || $holdStatus === 'hold_only' || !empty($r['has_blocker']));
        $isOverdue = ((int)$r['current_stage'] < 8 && $delDateIso !== '' && $delDateIso <= $today);
        $isTodayDel = ($delDateIso === $today || stripos($displayProcessDetails, 'TODAY DELIVERY') !== false);

        $tot = (float)($r['total_cost'] ?? 0);
        $adv = (float)($r['advance_amount'] ?? 0);
        $bal = max(0.0, $tot - $adv);
        $pStatus = ($tot > 0 && $bal <= 0.01)
            ? 'full_payment'
            : (($tot > 0 && $adv > 0 && $bal > 0.01) ? 'half_payment' : 'unpaid');

        $am = $alertMap[$oid] ?? null;
        $redAlertCount = $am ? (int)$am['red_alert_count'] : 0;

        $missingFields = [];
        if ($rawIncharge === '') $missingFields[] = 'Incharge Name';
        if ($displayBranch === '') $missingFields[] = 'Branch';
        if ($rawOrderNo === '' && $paperOrderNo === '') $missingFields[] = 'Order No';
        if ($rawProcessDetails === '') $missingFields[] = 'Process Details';

        // Collect filter options from ALL orders before applying filters
        if ($displayIncharge !== '') $inchargeOptions[$displayIncharge] = true;
        if ($displayBranch !== '') $branchOptions[$displayBranch] = ['id' => $r['branch_id'], 'name' => $displayBranch];
        if (trim((string)$r['woodwork_category']) !== '') $categoryOptions[trim((string)$r['woodwork_category'])] = true;
        if (trim((string)$r['wood_species']) !== '') $woodOptions[trim((string)$r['wood_species'])] = true;
        if (trim((string)$r['priority']) !== '') $priorityOptions[trim((string)$r['priority'])] = true;

        // Apply all filters
        $cmpDate = $dateField === 'expected_delivery_date' ? $delDateIso : $orderDateIso;
        if ($fromDate !== null && ($cmpDate === '' || $cmpDate < $fromDate)) continue;
        if ($toDate !== null && ($cmpDate === '' || $cmpDate > $toDate)) continue;

        if ($inchargeFilter !== '' && strtolower($inchargeFilter) !== 'all') {
            if ($inchargeFilter === '__missing__') {
                if ($rawIncharge !== '') continue;
            } elseif (strcasecmp($displayIncharge, $inchargeFilter) !== 0) {
                continue;
            }
        }
        if ($branchIdFilter !== '' && strtolower($branchIdFilter) !== 'all') {
            if ((string)($r['branch_id'] ?? '') !== $branchIdFilter) continue;
        }
        if ($branchNameFilter !== '' && strtolower($branchNameFilter) !== 'all') {
            if (strcasecmp($displayBranch, $branchNameFilter) !== 0) continue;
        }
        if ($holdFilter === 'any_hold' && !$isHold) continue;
        if ($holdFilter === 'date_hold' && $holdStatus !== 'date_hold') continue;
        if ($holdFilter === 'hold_only' && $holdStatus !== 'hold_only') continue;
        if ($holdFilter === 'no_hold' && $isHold) continue;

        $dsVal = strtolower((string)($r['delivery_status'] ?? 'pending'));
        if (in_array($deliveryFilter, ['pending', 'half_delivery', 'full_delivery'], true) && $dsVal !== $deliveryFilter) continue;
        if ($deliveryFilter === 'today_delivery' && !$isTodayDel) continue;
        if ($deliveryFilter === 'overdue' && !$isOverdue) continue;

        if ($stageFilter === 'incomplete' && (int)$r['current_stage'] >= 8) continue;
        if ($stageFilter === 'completed' && (int)$r['current_stage'] !== 8) continue;
        if (is_numeric($stageFilter) && (int)$r['current_stage'] !== (int)$stageFilter) continue;

        if ($categoryFilter !== '' && strtolower($categoryFilter) !== 'all') {
            if (stripos((string)$r['woodwork_category'], $categoryFilter) === false) continue;
        }
        if ($woodFilter !== '' && strtolower($woodFilter) !== 'all') {
            if (strcasecmp((string)$r['wood_species'], $woodFilter) !== 0) continue;
        }
        if ($priorityFilter !== '' && strtolower($priorityFilter) !== 'all') {
            if (strcasecmp((string)$r['priority'], $priorityFilter) !== 0) continue;
        }
        if (in_array($paymentFilter, ['unpaid', 'half_payment', 'full_payment'], true) && $pStatus !== $paymentFilter) continue;

        if ($highlightOnly && !$isHighlighted) continue;
        if ($missingOnly && empty($missingFields)) continue;
        if ($blockerOnly && empty($r['has_blocker'])) continue;
        if ($redAlertOnly && $redAlertCount <= 0) continue;

        if ($search !== '') {
            $haystack = strtolower(implode(' ', [
                $displayIncharge,
                $displayBranch,
                $displayOrderNo,
                (string)$r['job_id'],
                $displayCustomer,
                $displayOrderDate,
                $displayDeliveryDate,
                $displayProcessDetails,
                (string)$r['woodwork_category'],
                (string)$r['wood_species'],
                (string)($r['production_place'] ?? ''),
            ]));
            if (strpos($haystack, strtolower($search)) === false) continue;
        }

        $summary['total_orders']++;
        if ($isHold) $summary['hold_count']++;
        if ($isTodayDel) $summary['today_delivery_count']++;
        if ($dsVal === 'half_delivery') $summary['half_delivery_count']++;
        if ($isHighlighted) $summary['highlighted_count']++;
        if (!empty($missingFields)) $summary['missing_details_count']++;
        if ($isOverdue) $summary['overdue_count']++;

        $rows[] = [
            'id' => $oid,
            'job_id' => (string)$r['job_id'],
            'incharge_name' => $rawIncharge,
            'display_incharge' => $displayIncharge,
            'branch_id' => $r['branch_id'] ? (int)$r['branch_id'] : null,
            'branch_name' => (string)($r['branch_name'] ?? ''),
            'display_branch' => $displayBranch,
            'report_order_no' => $rawOrderNo,
            'display_order_no' => $displayOrderNo,
            'customer_name' => (string)$r['customer_name'],
            'customer_mobile' => $custMob,
            'display_customer' => $displayCustomer,
            'order_date_iso' => $orderDateIso,
            'display_order_date' => $displayOrderDate,
            'delivery_date_iso' => $delDateIso,
            'delivery_hold_status' => $holdStatus,
            'display_delivery_date' => $displayDeliveryDate,
            'process_details_note' => $rawProcessDetails,
            'display_process_details' => $displayProcessDetails,
            'is_highlighted' => $isHighlighted,
            'is_hold' => $isHold,
            'is_overdue' => $isOverdue,
            'delivery_status' => $dsVal,
            'current_stage' => (int)$r['current_stage'],
            'current_stage_name' => (string)$r['current_stage_name'],
            'woodwork_category' => (string)$r['woodwork_category'],
            'wood_species' => (string)$r['wood_species'],
            'quantity' => (int)$r['quantity'],
            'priority' => (string)$r['priority'],
            'payment_status' => $pStatus,
            'has_blocker' => !empty($r['has_blocker']),
            'red_alert_count' => $redAlertCount,
            'missing_fields' => $missingFields,
        ];
    }

    // Sort rows cleanly
    usort($rows, function ($a, $b) use ($sortBy) {
        return match ($sortBy) {
            'order_date_desc' => strcmp($b['order_date_iso'], $a['order_date_iso']) ?: ($b['id'] <=> $a['id']),
            'order_date_asc' => strcmp($a['order_date_iso'], $b['order_date_iso']) ?: ($a['id'] <=> $b['id']),
            'delivery_date_asc' => strcmp($a['delivery_date_iso'], $b['delivery_date_iso']) ?: ($a['id'] <=> $b['id']),
            'delivery_date_desc' => strcmp($b['delivery_date_iso'], $a['delivery_date_iso']) ?: ($b['id'] <=> $a['id']),
            'branch' => strcmp($a['display_branch'], $b['display_branch']) ?: strcmp($a['order_date_iso'], $b['order_date_iso']),
            'order_no' => strnatcasecmp($a['display_order_no'], $b['display_order_no']),
            default => strcmp($a['display_incharge'], $b['display_incharge'])
                ?: strcmp($a['order_date_iso'], $b['order_date_iso'])
                ?: ($a['id'] <=> $b['id']),
        };
    });

    $inchargeList = array_keys($inchargeOptions);
    sort($inchargeList);
    $branchList = array_values($branchOptions);
    usort($branchList, fn($a, $b) => strcmp($a['name'], $b['name']));
    $catList = array_keys($categoryOptions);
    sort($catList);
    $woodList = array_keys($woodOptions);
    sort($woodList);
    $priList = array_keys($priorityOptions);

    $reportDateIso = normalizeIsoDateQueryPhp($query['report_date'] ?? null) ?? $today;
    $reportDateShort = formatReadymadeShortDatePhp($reportDateIso);
    $rawTitle = trim((string)($query['report_title'] ?? ''));
    $baseTitle = $rawTitle !== '' ? strtoupper($rawTitle) : 'CHENNAI & THANJAVUR DIVISION READYMADE REPORT';
    $bannerTitle = trim($baseTitle . ' ' . $reportDateShort);

    return [
        'banner_title' => $bannerTitle,
        'report_date_short' => $reportDateShort,
        'rows' => $rows,
        'summary' => $summary,
        'filter_options' => [
            'incharge_names' => $inchargeList,
            'branches' => $branchList,
            'categories' => $catList,
            'wood_species' => $woodList,
            'priorities' => $priList,
        ],
    ];
}

function handleReportsRoutes(string $method, array $segments): void {
    $authUser = requireRoles(['admin', 'owner', 'production']);
    $pdo = getDb();
    $isWorkshop = ((string)($authUser['role'] ?? '')) === 'production';

    // GET /api/reports/readymade — Full multi-filter Division Readymade Report matching the NEW ORDER Excel format
    if ($method === 'GET' && ($segments[0] ?? '') === 'readymade') {
        requireRoles(['admin', 'owner']);
        $data = fetchReadymadeReportPhp($pdo, $_GET);
        jsonResponse([
            'success' => true,
            'banner_title' => $data['banner_title'],
            'report_date_short' => $data['report_date_short'],
            'total' => count($data['rows']),
            'rows' => $data['rows'],
            'summary' => $data['summary'],
            'filter_options' => $data['filter_options'],
        ]);
    }

    // GET /api/reports/export/readymade-excel (or readymade-xlsx) — Exact "NEW ORDER" styled .xlsx download
    if ($method === 'GET' && ($segments[0] ?? '') === 'export' && in_array($segments[1] ?? '', ['readymade-excel', 'readymade-xlsx'], true)) {
        requireRoles(['admin', 'owner']);
        $data = fetchReadymadeReportPhp($pdo, $_GET);
        $excelRows = [];
        foreach ($data['rows'] as $r) {
            $excelRows[] = [
                'cells' => [
                    $r['display_incharge'],
                    $r['display_branch'],
                    $r['display_order_no'],
                    $r['display_customer'],
                    $r['display_order_date'],
                    $r['display_delivery_date'],
                    $r['display_process_details'],
                ],
                'highlight_process' => !empty($r['is_highlighted']),
            ];
        }
        $xlsxBytes = buildReadymadeReportXlsxPhp($data['banner_title'], $excelRows, 'NEW ORDER');
        $fname = 'Readymade_Report_' . ($data['report_date_short'] ?: date('d.m.y')) . '.xlsx';
        header('Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        header('Content-Disposition: attachment; filename="' . $fname . '"');
        header('Content-Length: ' . strlen($xlsxBytes));
        echo $xlsxBytes;
        exit;
    }

    // GET /api/reports/export/readymade-csv — Exact 7-column Readymade Report CSV
    if ($method === 'GET' && ($segments[0] ?? '') === 'export' && ($segments[1] ?? '') === 'readymade-csv') {
        requireRoles(['admin', 'owner']);
        $data = fetchReadymadeReportPhp($pdo, $_GET);
        $fname = 'Readymade_Report_' . ($data['report_date_short'] ?: date('d.m.y')) . '.csv';
        header('Content-Type: text/csv; charset=utf-8');
        header('Content-Disposition: attachment; filename="' . $fname . '"');
        $out = fopen('php://output', 'w');
        fwrite($out, "\xEF\xBB\xBF");
        fputcsv($out, [$data['banner_title']]);
        fputcsv($out, ['INCHARGE NAME', 'BRANCH', 'ORDER NO', 'CUSTOMER NAME', 'ORDER DATE', 'DELIVERY DATE', 'PROCESS DETAILS']);
        foreach ($data['rows'] as $r) {
            fputcsv($out, [
                $r['display_incharge'],
                $r['display_branch'],
                $r['display_order_no'],
                $r['display_customer'],
                $r['display_order_date'],
                $r['display_delivery_date'],
                $r['display_process_details'],
            ]);
        }
        fclose($out);
        exit;
    }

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

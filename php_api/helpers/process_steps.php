<?php

const PROCESS_DEADLINE_HOUR = 21; // 9:00 PM IST

const TRACKABLE_PROCESS_STEPS = [
    6 => 'Design Confirmation Date',
    7 => 'Raw Material Collection Date',
    8 => 'Raw Material Received Date',
    9 => 'Seasoning 1st Stage',
    10 => 'Seasoning 2nd Stage',
    11 => 'Seasoning 3rd Stage',
    12 => 'Natural Seasoning 1st Stage',
    13 => 'Natural Seasoning 2nd Stage',
    14 => 'Plaining Process 1st Stage',
    15 => 'Plaining Process 2nd Stage',
    16 => 'Wood on Wheels Loading Date',
    17 => 'Wood on Wheels 1st Stage',
    18 => 'Wood on Wheels 2nd Stage',
    19 => 'Carpenter Process 1st Stage',
    20 => 'Carpenter Process 2nd Stage',
    21 => 'CNC Process 1st Stage',
    22 => 'CNC Process 2nd Stage',
    23 => 'Hand Carving Process 1st Stage',
    24 => 'Hand Carving Process 2nd Stage',
    25 => 'Grill Process 1st Stage',
    26 => 'Grill Process 2nd Stage',
    27 => 'Finishing Process (Emery)',
    28 => 'Finishing Process (Primer)',
    29 => 'Finishing Process (Sealer)',
    30 => 'Finishing Process (Matte)',
    31 => 'Finishing Process (Glossy)',
    32 => 'Finishing Dry Process',
    33 => 'Quality Checking Process',
    34 => 'Loading Date',
    35 => 'Lorry Transport',
    36 => 'Delivery Date in Showroom',
];

function formatProcessShortDatePhp(?string $raw): string {
    $s = trim((string)$raw);
    if ($s === '' || $s === 'null' || $s === '-') {
        return '-';
    }
    $iso = parseProcessDateToIsoPhp($s);
    if ($iso !== null) {
        $ts = strtotime($iso);
        if ($ts !== false) {
            return date('d.m.y', $ts);
        }
    }
    $ts = strtotime($s);
    if ($ts === false) {
        return $s;
    }
    return date('d.m.y', $ts);
}

/**
 * Parses common process date formats (YYYY-MM-DD, DD.MM.YY, DD.MM.YYYY, DD/MM/YY, DD/MM/YYYY, DD-MM-YYYY)
 * into a canonical ISO date string (YYYY-MM-DD), or returns null if empty / '-' / invalid.
 */
function parseProcessDateToIsoPhp(?string $raw): ?string {
    $s = trim((string)$raw);
    if ($s === '' || $s === '-' || strtolower($s) === 'null') {
        return null;
    }

    // YYYY-MM-DD (optionally with time suffix)
    if (preg_match('/^(\d{4})-(\d{1,2})-(\d{1,2})(?:\b|[T\s])/', $s, $m)) {
        $y = (int)$m[1];
        $mo = (int)$m[2];
        $d = (int)$m[3];
        if (checkdate($mo, $d, $y)) {
            return sprintf('%04d-%02d-%02d', $y, $mo, $d);
        }
        return null;
    }

    // DD.MM.YY, DD.MM.YYYY, DD/MM/YY, DD/MM/YYYY, DD-MM-YY, DD-MM-YYYY
    if (preg_match('/^(\d{1,2})[.\/-](\d{1,2})[.\/-](\d{2,4})$/', $s, $m)) {
        $d = (int)$m[1];
        $mo = (int)$m[2];
        $y = (int)$m[3];
        if ($y < 100) {
            $y += 2000;
        }
        if (checkdate($mo, $d, $y)) {
            return sprintf('%04d-%02d-%02d', $y, $mo, $d);
        }
        return null;
    }

    $ts = strtotime($s);
    if ($ts !== false) {
        return date('Y-m-d', $ts);
    }
    return null;
}

function isProcessStepDonePhp(array $row): bool {
    $act = trim((string)($row['actual_date'] ?? ''));
    return $act !== '' && $act !== '-' && strtolower($act) !== 'null';
}

function evaluateProcessStepStatusPhp(array $row, ?string $todayIso = null, ?int $currentHour = null): array {
    $sNo = (int)($row['s_no'] ?? 0);
    $todayIso = $todayIso ?? date('Y-m-d');
    $currentHour = $currentHour ?? (int)date('H');

    $plannedIso = !empty($row['planned_date_iso'])
        ? parseProcessDateToIsoPhp((string)$row['planned_date_iso'])
        : parseProcessDateToIsoPhp((string)($row['planning_date'] ?? ''));

    $row['planned_date_iso'] = $plannedIso;
    $row['notify_enabled'] = (int)($row['notify_enabled'] ?? 0);
    $row['notify_production'] = array_key_exists('notify_production', $row) ? (int)$row['notify_production'] : 1;
    $row['notify_owner'] = array_key_exists('notify_owner', $row) ? (int)$row['notify_owner'] : 1;

    if ($sNo < 6) {
        $row['is_done'] = false;
        $row['is_due_today'] = false;
        $row['is_red_alert'] = false;
        $row['overdue_days'] = 0;
        $row['deadline_status'] = 'header';
        return $row;
    }

    $isDone = isProcessStepDonePhp($row);
    $isDueToday = false;
    $isRedAlert = false;
    $overdueDays = 0;
    $deadlineStatus = 'unscheduled';

    if ($isDone) {
        $deadlineStatus = 'done';
    } elseif ($plannedIso !== null) {
        if ($plannedIso < $todayIso) {
            $isRedAlert = true;
            $deadlineStatus = 'red_alert';
            $d1 = strtotime($plannedIso);
            $d2 = strtotime($todayIso);
            $overdueDays = ($d1 !== false && $d2 !== false) ? max(1, (int)round(($d2 - $d1) / 86400)) : 1;
        } elseif ($plannedIso === $todayIso) {
            if ($currentHour >= PROCESS_DEADLINE_HOUR) {
                $isRedAlert = true;
                $deadlineStatus = 'red_alert';
                $overdueDays = 0;
            } else {
                $isDueToday = true;
                $deadlineStatus = 'due_today';
            }
        } else {
            $deadlineStatus = 'scheduled';
        }
    }

    $row['is_done'] = $isDone;
    $row['is_due_today'] = $isDueToday;
    $row['is_red_alert'] = $isRedAlert;
    $row['overdue_days'] = $overdueDays;
    $row['deadline_status'] = $deadlineStatus;
    return $row;
}

function backfillProcessPlannedDatesIsoPhp(PDO $pdo): void {
    static $done = false;
    if ($done) return;
    $done = true;

    try {
        $rows = $pdo->query(
            "SELECT id, planning_date
             FROM order_process_steps
             WHERE s_no >= 6
               AND planned_date_iso IS NULL
               AND planning_date IS NOT NULL
               AND TRIM(planning_date) != ''
               AND TRIM(planning_date) != '-'
             LIMIT 500"
        )->fetchAll();
        if (!$rows) return;
        $upd = $pdo->prepare('UPDATE order_process_steps SET planned_date_iso = ? WHERE id = ?');
        foreach ($rows as $r) {
            $iso = parseProcessDateToIsoPhp((string)$r['planning_date']);
            if ($iso !== null) {
                $upd->execute([$iso, (int)$r['id']]);
            }
        }
    } catch (Throwable $e) {
        // Ignore if table not ready
    }
}

function resolveTargetJobItemIdPhp(PDO $pdo, int $orderId, int $requestedJobItemId = 0): int {
    try {
        $jStmt = $pdo->prepare('SELECT id, job_index FROM order_jobs WHERE order_id = ? ORDER BY job_index ASC, id ASC');
        $jStmt->execute([$orderId]);
        $jobs = $jStmt->fetchAll();
    } catch (Throwable $e) {
        return 0;
    }

    if (empty($jobs)) {
        return 0;
    }

    $firstJobId = (int)$jobs[0]['id'];
    $targetId = $requestedJobItemId > 0 ? $requestedJobItemId : $firstJobId;

    // Validate target exists in this order
    $valid = false;
    foreach ($jobs as $j) {
        if ((int)$j['id'] === $targetId) {
            $valid = true;
            break;
        }
    }
    if (!$valid) {
        $targetId = $firstJobId;
    }

    // One-time migration: if legacy process rows exist with job_item_id = 0, attach them to the first job
    if ($firstJobId > 0) {
        try {
            $leg = $pdo->prepare('SELECT COUNT(*) FROM order_process_steps WHERE order_id = ? AND job_item_id = 0');
            $leg->execute([$orderId]);
            if ((int)$leg->fetchColumn() > 0) {
                $existingFirst = $pdo->prepare('SELECT COUNT(*) FROM order_process_steps WHERE order_id = ? AND job_item_id = ?');
                $existingFirst->execute([$orderId, $firstJobId]);
                if ((int)$existingFirst->fetchColumn() === 0) {
                    $pdo->prepare('UPDATE order_process_steps SET job_item_id = ? WHERE order_id = ? AND job_item_id = 0')
                        ->execute([$firstJobId, $orderId]);
                }
            }
        } catch (Throwable $ignored) {
            // Ignore
        }
    }

    return $targetId;
}

function initOrSyncOrderProcessStepsPhp(PDO $pdo, int $orderId, array $orderRow = [], int $jobItemId = 0): int {
    ensureAppSchemaPhp($pdo);
    $resolvedJobId = resolveTargetJobItemIdPhp($pdo, $orderId, $jobItemId);

    if (empty($orderRow['job_id']) || !array_key_exists('customer_name', $orderRow) || !array_key_exists('assigned_production_user_name', $orderRow)) {
        $stmt = $pdo->prepare(
            'SELECT o.id, o.job_id, o.production_place, o.created_at, o.expected_delivery_date,
                    c.name AS customer_name,
                    pu.name AS assigned_production_user_name
             FROM orders o
             LEFT JOIN customers c ON c.id = o.customer_id
             LEFT JOIN users pu ON pu.id = o.assigned_production_user_id
             WHERE o.id = ? LIMIT 1'
        );
        $stmt->execute([$orderId]);
        $fetched = $stmt->fetch();
        if (!$fetched) {
            return $resolvedJobId;
        }
        $orderRow = array_merge($fetched, $orderRow);
    }

    $jobId = trim((string)($orderRow['job_id'] ?? ('Order #' . $orderId)));
    if ($resolvedJobId > 0) {
        try {
            $jiStmt = $pdo->prepare('SELECT job_index, job_code, woodwork_category FROM order_jobs WHERE id = ? AND order_id = ? LIMIT 1');
            $jiStmt->execute([$resolvedJobId, $orderId]);
            $jiRow = $jiStmt->fetch();
            if ($jiRow) {
                $code = trim((string)($jiRow['job_code'] ?? $jobId));
                $cat = trim((string)($jiRow['woodwork_category'] ?? ''));
                $jobId = $cat !== '' ? "$code ($cat)" : $code;
            }
        } catch (Throwable $ignored) {
            // Ignore
        }
    }
    $place = trim((string)($orderRow['production_place'] ?? ''));
    $branchLabel = $place !== '' ? "$jobId • $place" : $jobId;
    $orderDate = formatProcessShortDatePhp((string)($orderRow['created_at'] ?? date('Y-m-d')));
    $custName = trim((string)($orderRow['customer_name'] ?? 'Customer'));
    $mgrName = trim((string)($orderRow['assigned_production_user_name'] ?? ''));
    if ($mgrName === '') {
        $mgrName = 'Unassigned';
    }
    $deliveryDate = formatProcessShortDatePhp((string)($orderRow['expected_delivery_date'] ?? ''));

    $headerRows = [
        1 => $branchLabel,
        2 => "Order Date - $orderDate",
        3 => "Customer Name - $custName",
        4 => "Production Manager Name - $mgrName",
        5 => "Delivery Date - $deliveryDate",
    ];

    $upsertHeader = $pdo->prepare(
        'INSERT INTO order_process_steps (order_id, job_item_id, s_no, process_name, planning_date, actual_date, is_readonly)
         VALUES (?, ?, ?, ?, NULL, NULL, 1)
         ON DUPLICATE KEY UPDATE process_name = VALUES(process_name), is_readonly = 1'
    );
    foreach ($headerRows as $sNo => $label) {
        $upsertHeader->execute([$orderId, $resolvedJobId, $sNo, $label]);
    }

    $insertStep = $pdo->prepare(
        'INSERT IGNORE INTO order_process_steps (order_id, job_item_id, s_no, process_name, planning_date, actual_date, is_readonly)
         VALUES (?, ?, ?, ?, NULL, NULL, 0)'
    );
    foreach (TRACKABLE_PROCESS_STEPS as $sNo => $label) {
        $insertStep->execute([$orderId, $resolvedJobId, $sNo, $label]);
    }

    return $resolvedJobId;
}

function getOrderProcessStepsPhp(PDO $pdo, int $orderId, bool $maskCustomerForWorkshop = false, array $orderRow = [], int $jobItemId = 0): array {
    $resolvedJobId = initOrSyncOrderProcessStepsPhp($pdo, $orderId, $orderRow, $jobItemId);
    backfillProcessPlannedDatesIsoPhp($pdo);

    $stmt = $pdo->prepare(
        'SELECT s.id, s.order_id, s.job_item_id, s.s_no, s.process_name, s.planning_date, s.planned_date_iso,
                s.actual_date, s.notify_enabled, s.notify_production, s.notify_owner, s.notify_message,
                s.completed_at, s.revert_reason, s.reverted_at, s.reverted_by,
                s.is_readonly, s.updated_by, s.notes, s.updated_at,
                u.name AS updated_by_name,
                ru.name AS reverted_by_name
         FROM order_process_steps s
         LEFT JOIN users u ON u.id = s.updated_by
         LEFT JOIN users ru ON ru.id = s.reverted_by
         WHERE s.order_id = ? AND s.job_item_id = ?
         ORDER BY s.s_no ASC'
    );
    $stmt->execute([$orderId, $resolvedJobId]);
    $rows = $stmt->fetchAll();

    $todayIso = date('Y-m-d');
    $currentHour = (int)date('H');
    $jobRef = trim((string)($orderRow['job_id'] ?? ('#' . $orderId)));

    foreach ($rows as &$r) {
        if ($maskCustomerForWorkshop && (int)$r['s_no'] === 3) {
            $r['process_name'] = "Customer Name - Protected ($jobRef)";
        }
        $r = evaluateProcessStepStatusPhp($r, $todayIso, $currentHour);
    }

    return $rows;
}

function summarizeProcessProgressPhp(array $steps): array {
    $doneCount = 0;
    $plannedCount = 0;
    $redAlertSteps = [];
    $dueTodaySteps = [];
    $lastDoneName = '';
    $lastDoneSno = 0;
    $isRow36Done = false;

    $todayIso = date('Y-m-d');
    $currentHour = (int)date('H');

    foreach ($steps as $r) {
        $sNo = (int)($r['s_no'] ?? 0);
        if ($sNo < 6) {
            continue;
        }
        $eval = array_key_exists('is_red_alert', $r) ? $r : evaluateProcessStepStatusPhp($r, $todayIso, $currentHour);
        $plan = trim((string)($eval['planning_date'] ?? ''));
        if ($plan !== '' && $plan !== '-') {
            $plannedCount++;
        }
        if (!empty($eval['is_done'])) {
            $doneCount++;
            if ($sNo >= $lastDoneSno) {
                $lastDoneSno = $sNo;
                $lastDoneName = (string)($eval['process_name'] ?? '');
            }
            if ($sNo === 36) {
                $isRow36Done = true;
            }
        } elseif (!empty($eval['is_red_alert'])) {
            $redAlertSteps[] = [
                's_no' => $sNo,
                'process_name' => (string)($eval['process_name'] ?? ''),
                'planning_date' => $plan,
                'planned_date_iso' => $eval['planned_date_iso'],
                'overdue_days' => (int)($eval['overdue_days'] ?? 0),
            ];
        } elseif (!empty($eval['is_due_today'])) {
            $dueTodaySteps[] = [
                's_no' => $sNo,
                'process_name' => (string)($eval['process_name'] ?? ''),
                'planning_date' => $plan,
                'planned_date_iso' => $eval['planned_date_iso'],
            ];
        }
    }

    $totalTrackable = count(TRACKABLE_PROCESS_STEPS); // 31 steps (6..36)
    if ($isRow36Done) {
        $stageNum = 8;
        $stageName = 'Delivery Date in Showroom';
    } elseif ($doneCount > 0) {
        $stageNum = min(7, max(2, 2 + (int)floor(($doneCount / (float)$totalTrackable) * 5)));
        $stageName = $lastDoneName !== '' ? $lastDoneName : 'In Progress';
    } else {
        // Stay in Stage 1 (New) even if Sales has set planning dates, until Production marks the first process Done
        $stageNum = 1;
        $stageName = 'Pending / New Job';
    }

    return [
        'done_count' => $doneCount,
        'planned_count' => $plannedCount,
        'total_steps' => $totalTrackable,
        'stage_number' => $stageNum,
        'stage_name' => $stageName,
        'red_alert_count' => count($redAlertSteps),
        'due_today_count' => count($dueTodaySteps),
        'red_alert_steps' => $redAlertSteps,
        'due_today_steps' => $dueTodaySteps,
    ];
}

function summarizeOrderAllJobsProgressPhp(PDO $pdo, int $orderId, bool $maskCustomerForWorkshop = false, array $orderRow = []): array {
    try {
        $jStmt = $pdo->prepare('SELECT id FROM order_jobs WHERE order_id = ? ORDER BY job_index ASC, id ASC');
        $jStmt->execute([$orderId]);
        $jobIds = array_map('intval', $jStmt->fetchAll(PDO::FETCH_COLUMN));
    } catch (Throwable $e) {
        $jobIds = [];
    }
    if (empty($jobIds)) {
        $steps = getOrderProcessStepsPhp($pdo, $orderId, $maskCustomerForWorkshop, $orderRow, 0);
        return summarizeProcessProgressPhp($steps);
    }

    $totalDone = 0;
    $totalPlanned = 0;
    $totalSteps = 0;
    $allRed = [];
    $allDue = [];
    $allCompletedJobs = true;
    $lastDoneName = '';
    $lastDoneSno = 0;

    foreach ($jobIds as $jid) {
        $steps = getOrderProcessStepsPhp($pdo, $orderId, $maskCustomerForWorkshop, $orderRow, $jid);
        $sub = summarizeProcessProgressPhp($steps);
        $totalDone += $sub['done_count'];
        $totalPlanned += $sub['planned_count'];
        $totalSteps += $sub['total_steps'];
        if ((int)$sub['stage_number'] !== 8) {
            $allCompletedJobs = false;
        }
        foreach ($sub['red_alert_steps'] as $rs) {
            $rs['job_item_id'] = $jid;
            $allRed[] = $rs;
        }
        foreach ($sub['due_today_steps'] as $ds) {
            $ds['job_item_id'] = $jid;
            $allDue[] = $ds;
        }
        foreach ($steps as $st) {
            $sNo = (int)($st['s_no'] ?? 0);
            if ($sNo >= 6 && !empty($st['is_done']) && $sNo >= $lastDoneSno) {
                $lastDoneSno = $sNo;
                $lastDoneName = (string)($st['process_name'] ?? '');
            }
        }
    }

    if ($allCompletedJobs && $totalSteps > 0) {
        $stageNum = 8;
        $stageName = 'Delivery Date in Showroom';
    } elseif ($totalDone > 0) {
        $stageNum = min(7, max(2, 2 + (int)floor(($totalDone / max(1, (float)$totalSteps)) * 5)));
        $stageName = $lastDoneName !== '' ? $lastDoneName : 'In Progress';
    } else {
        $stageNum = 1;
        $stageName = 'Pending / New Job';
    }

    return [
        'done_count' => $totalDone,
        'planned_count' => $totalPlanned,
        'total_steps' => $totalSteps,
        'stage_number' => $stageNum,
        'stage_name' => $stageName,
        'red_alert_count' => count($allRed),
        'due_today_count' => count($allDue),
        'red_alert_steps' => $allRed,
        'due_today_steps' => $allDue,
    ];
}

function getOrderRedAlertMapPhp(PDO $pdo, array $orderIds): array {
    $ids = array_values(array_unique(array_filter(array_map('intval', $orderIds), fn($v) => $v > 0)));
    if (empty($ids)) {
        return [];
    }

    backfillProcessPlannedDatesIsoPhp($pdo);

    $placeholders = implode(',', array_fill(0, count($ids), '?'));
    $stmt = $pdo->prepare(
        "SELECT order_id, job_item_id, s_no, process_name, planning_date, planned_date_iso, actual_date,
                notify_enabled, notify_production, notify_owner
         FROM order_process_steps
         WHERE order_id IN ($placeholders) AND s_no >= 6
         ORDER BY order_id ASC, job_item_id ASC, s_no ASC"
    );
    $stmt->execute($ids);
    $rows = $stmt->fetchAll();

    $todayIso = date('Y-m-d');
    $currentHour = (int)date('H');
    $map = [];

    foreach ($rows as $r) {
        $oid = (int)$r['order_id'];
        if (!isset($map[$oid])) {
            $map[$oid] = [
                'process_planned_count' => 0,
                'red_alert_count' => 0,
                'red_alert_steps' => [],
                'due_today_count' => 0,
                'due_today_steps' => [],
            ];
        }

        $eval = evaluateProcessStepStatusPhp($r, $todayIso, $currentHour);
        $plan = trim((string)($eval['planning_date'] ?? ''));
        if ($plan !== '' && $plan !== '-') {
            $map[$oid]['process_planned_count']++;
        }

        if (!empty($eval['is_red_alert'])) {
            $map[$oid]['red_alert_count']++;
            $map[$oid]['red_alert_steps'][] = [
                's_no' => (int)$eval['s_no'],
                'process_name' => (string)$eval['process_name'],
                'planning_date' => $plan,
                'planned_date_iso' => $eval['planned_date_iso'],
                'overdue_days' => (int)$eval['overdue_days'],
            ];
        } elseif (!empty($eval['is_due_today'])) {
            $map[$oid]['due_today_count']++;
            $map[$oid]['due_today_steps'][] = [
                's_no' => (int)$eval['s_no'],
                'process_name' => (string)$eval['process_name'],
                'planning_date' => $plan,
                'planned_date_iso' => $eval['planned_date_iso'],
            ];
        }
    }

    return $map;
}

/**
 * Computes per-job (order_id -> job_item_id) pending steps count and last update details
 * across a batch of orders in a single SQL query for order list tables/cards.
 */
function getOrderJobsProgressSummaryMapPhp(PDO $pdo, array $orderIds): array {
    $ids = array_values(array_unique(array_filter(array_map('intval', $orderIds), fn($v) => $v > 0)));
    if (empty($ids)) {
        return [];
    }

    $totalTrackable = count(TRACKABLE_PROCESS_STEPS);
    $placeholders = implode(',', array_fill(0, count($ids), '?'));
    $stmt = $pdo->prepare(
        "SELECT order_id, job_item_id, s_no, process_name, planning_date, planned_date_iso,
                actual_date, completed_at, reverted_at, updated_at, updated_by
         FROM order_process_steps
         WHERE order_id IN ($placeholders) AND s_no >= 6
         ORDER BY order_id ASC, job_item_id ASC, s_no ASC"
    );
    $stmt->execute($ids);
    $rows = $stmt->fetchAll();

    $todayIso = date('Y-m-d');
    $currentHour = (int)date('H');
    $map = [];

    foreach ($rows as $r) {
        $oid = (int)$r['order_id'];
        $jid = (int)($r['job_item_id'] ?? 0);
        if (!isset($map[$oid][$jid])) {
            $map[$oid][$jid] = [
                'total_steps' => $totalTrackable,
                'done_steps' => 0,
                'pending_steps' => $totalTrackable,
                'planned_steps' => 0,
                'red_alert_count' => 0,
                'next_pending_step' => null,
                'last_update_step' => null,
                'last_update_at' => null,
                'last_update_status' => 'Pending',
                '_last_ts' => 0,
            ];
        }

        $eval = evaluateProcessStepStatusPhp($r, $todayIso, $currentHour);
        $entry = &$map[$oid][$jid];
        $plan = trim((string)($eval['planning_date'] ?? ''));
        $isDone = !empty($eval['is_done']);
        if ($plan !== '' && $plan !== '-') {
            $entry['planned_steps']++;
        }
        if ($isDone) {
            $entry['done_steps']++;
        } elseif ($entry['next_pending_step'] === null) {
            $entry['next_pending_step'] = '#' . (int)$r['s_no'] . ' ' . (string)$r['process_name'];
        }
        if (!empty($eval['is_red_alert'])) {
            $entry['red_alert_count']++;
        }

        $hasActivity = $isDone
            || ($plan !== '' && $plan !== '-')
            || !empty($r['completed_at'])
            || !empty($r['reverted_at'])
            || !empty($r['updated_by']);
        if ($hasActivity) {
            $candidateAt = !empty($r['completed_at'])
                ? (string)$r['completed_at']
                : (!empty($r['reverted_at'])
                    ? (string)$r['reverted_at']
                    : (string)($r['updated_at'] ?? ''));
            $ts = $candidateAt !== '' ? (strtotime($candidateAt) ?: 0) : 0;
            if ($ts >= $entry['_last_ts']) {
                $entry['_last_ts'] = $ts;
                $entry['last_update_at'] = $candidateAt !== '' ? $candidateAt : null;
                $entry['last_update_step'] = '#' . (int)$r['s_no'] . ' ' . (string)$r['process_name'];
                if ($isDone) {
                    $entry['last_update_status'] = 'Done';
                } elseif (!empty($r['reverted_at'])) {
                    $entry['last_update_status'] = 'Reverted';
                } elseif ($plan !== '' && $plan !== '-') {
                    $entry['last_update_status'] = 'Scheduled';
                } else {
                    $entry['last_update_status'] = 'Updated';
                }
            }
        }
        unset($entry);
    }

    foreach ($map as $oid => &$byJob) {
        foreach ($byJob as $jid => &$e) {
            $e['pending_steps'] = max(0, $e['total_steps'] - $e['done_steps']);
            if ($e['pending_steps'] === 0) {
                $e['next_pending_step'] = 'All Completed';
            }
            unset($e['_last_ts']);
        }
        unset($e);
    }
    unset($byJob);

    return $map;
}

/**
 * Batch saves Sales/Admin process schedule dates and notification settings (rows 6..36).
 * Preserves actual_date / completion status (which is managed by Production).
 */
function saveOrderProcessSchedulePhp(PDO $pdo, int $orderId, array $stepsInput, int $userId, int $jobItemId = 0): array {
    $resolvedJobId = initOrSyncOrderProcessStepsPhp($pdo, $orderId, [], $jobItemId);

    $upd = $pdo->prepare(
        'UPDATE order_process_steps
         SET planning_date = ?,
             planned_date_iso = ?,
             notify_enabled = ?,
             notify_production = ?,
             notify_owner = ?,
             notify_message = ?,
             updated_by = ?
         WHERE order_id = ? AND job_item_id = ? AND s_no = ?'
    );

    $updatedCount = 0;
    $datedCount = 0;

    foreach ($stepsInput as $item) {
        if (!is_array($item)) continue;
        $sNo = (int)($item['s_no'] ?? 0);
        if ($sNo < 6 || $sNo > 36) {
            throw new InvalidArgumentException('Rows 1 to 5 are auto-filled. Only process rows 6 to 36 can be scheduled.');
        }

        $rawPlan = trim((string)($item['planning_date'] ?? ($item['planned_date_iso'] ?? '')));
        $plannedIso = null;
        $planDisplay = null;
        if ($rawPlan === '-') {
            $planDisplay = '-';
            $plannedIso = null;
        } elseif ($rawPlan !== '') {
            $plannedIso = parseProcessDateToIsoPhp($rawPlan);
            if ($plannedIso !== null) {
                $planDisplay = formatProcessShortDatePhp($plannedIso);
                $datedCount++;
            } else {
                $planDisplay = $rawPlan;
            }
        }

        $notifyEnabled = ($plannedIso !== null && !empty($item['notify_enabled'])) ? 1 : 0;
        $notifyProd = array_key_exists('notify_production', $item) ? (!empty($item['notify_production']) ? 1 : 0) : 1;
        $notifyOwner = array_key_exists('notify_owner', $item) ? (!empty($item['notify_owner']) ? 1 : 0) : 1;
        $notifyMsg = trim((string)($item['notify_message'] ?? ''));

        $upd->execute([
            $planDisplay,
            $plannedIso,
            $notifyEnabled,
            $notifyProd,
            $notifyOwner,
            $notifyMsg !== '' ? $notifyMsg : null,
            $userId,
            $orderId,
            $resolvedJobId,
            $sNo,
        ]);
        $updatedCount++;
    }

    $summary = summarizeOrderAllJobsProgressPhp($pdo, $orderId, false);

    // Only promote Stage 1 -> Stage 2 if order has no done steps yet; never overwrite assigned_production_user_id
    $ordStmt = $pdo->prepare('SELECT current_stage FROM orders WHERE id = ? LIMIT 1');
    $ordStmt->execute([$orderId]);
    $ord = $ordStmt->fetch();
    if ($ord && (int)$ord['current_stage'] <= 2 && $summary['done_count'] === 0) {
        $pdo->prepare('UPDATE orders SET current_stage = ?, current_stage_name = ? WHERE id = ?')
            ->execute([$summary['stage_number'], $summary['stage_name'], $orderId]);
    }

    if ($updatedCount > 0) {
        $jobTag = $resolvedJobId > 0 ? " [Job #$resolvedJobId]" : '';
        $note = "Process schedule saved{$jobTag} ({$summary['planned_count']} process date(s) set)";
        $pdo->prepare(
            'INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker)
             VALUES (?, ?, ?, ?, ?, 0)'
        )->execute([
            $orderId,
            $summary['stage_number'],
            'Process Schedule Updated',
            $userId,
            $note,
        ]);
    }

    return $summary;
}

function updateOrderProcessStepPhp(
    PDO $pdo,
    int $orderId,
    int $sNo,
    ?string $planningDate,
    ?string $actualDate,
    int $userId,
    ?string $notes = null,
    bool $updatePlanning = true,
    bool $updateActual = true,
    int $jobItemId = 0,
    bool $revertToPending = false,
    ?string $revertReason = null
): array {
    $resolvedJobId = initOrSyncOrderProcessStepsPhp($pdo, $orderId, [], $jobItemId);

    $ex = $pdo->prepare('SELECT * FROM order_process_steps WHERE order_id = ? AND job_item_id = ? AND s_no = ? LIMIT 1');
    $ex->execute([$orderId, $resolvedJobId, $sNo]);
    $row = $ex->fetch();
    if (!$row) {
        throw new InvalidArgumentException("Process row #$sNo not found");
    }

    $wasDone = isProcessStepDonePhp($row);
    $newPlan = $updatePlanning ? trim((string)$planningDate) : (string)($row['planning_date'] ?? '');
    $newPlanIso = $row['planned_date_iso'] ?? null;
    if ($updatePlanning) {
        if ($newPlan === '' || $newPlan === '-') {
            $newPlanIso = null;
        } else {
            $parsedIso = parseProcessDateToIsoPhp($newPlan);
            if ($parsedIso !== null) {
                $newPlanIso = $parsedIso;
                $newPlan = formatProcessShortDatePhp($parsedIso);
            } else {
                $newPlanIso = null;
            }
        }
    }

    if ($revertToPending) {
        $updateActual = true;
        $actualDate = '';
    }

    $newActual = $updateActual ? trim((string)$actualDate) : (string)($row['actual_date'] ?? '');
    $newCompletedAt = $row['completed_at'] ?? null;
    $newRevertReason = $row['revert_reason'] ?? null;
    $newRevertedAt = $row['reverted_at'] ?? null;
    $newRevertedBy = $row['reverted_by'] ?? null;

    $isReverting = $wasDone && ($revertToPending || ($updateActual && ($newActual === '' || $newActual === '-')));
    if ($isReverting) {
        $reasonTrim = trim((string)($revertReason ?? $notes ?? ''));
        if ($reasonTrim === '') {
            throw new InvalidArgumentException('Please enter a reason before reverting a completed process back to Pending.');
        }
        $newActual = '';
        $newCompletedAt = null;
        $newRevertReason = substr($reasonTrim, 0, 500);
        $newRevertedAt = date('Y-m-d H:i:s');
        $newRevertedBy = $userId;
    } elseif ($updateActual) {
        if ($newActual !== '' && $newActual !== '-') {
            $parsedActIso = parseProcessDateToIsoPhp($newActual);
            if ($parsedActIso !== null) {
                $newActual = formatProcessShortDatePhp($parsedActIso);
            }
            $newCompletedAt = date('Y-m-d H:i:s');
            $newRevertReason = null;
        } else {
            $newCompletedAt = null;
        }
    }

    $newNotes = $notes !== null ? trim($notes) : ($row['notes'] ?? null);

    $pdo->prepare(
        'UPDATE order_process_steps
         SET planning_date = ?,
             planned_date_iso = ?,
             actual_date = ?,
             completed_at = ?,
             revert_reason = ?,
             reverted_at = ?,
             reverted_by = ?,
             updated_by = ?,
             notes = ?
         WHERE order_id = ? AND job_item_id = ? AND s_no = ?'
    )->execute([
        $newPlan !== '' ? $newPlan : null,
        $newPlanIso,
        $newActual !== '' ? $newActual : null,
        $newCompletedAt,
        $newRevertReason,
        $newRevertedAt,
        $newRevertedBy,
        $userId,
        $newNotes !== '' ? $newNotes : null,
        $orderId,
        $resolvedJobId,
        $sNo,
    ]);

    // When marked Done, clear unread notifications for this step only if no other job in this order still has it pending+due
    if ($updateActual && $newActual !== '' && $newActual !== '-') {
        try {
            $pendingSame = $pdo->prepare(
                "SELECT COUNT(*) FROM order_process_steps
                 WHERE order_id = ? AND s_no = ?
                   AND (actual_date IS NULL OR TRIM(actual_date) = '' OR TRIM(actual_date) = '-')"
            );
            $pendingSame->execute([$orderId, $sNo]);
            if ((int)$pendingSame->fetchColumn() === 0) {
                $pdo->prepare(
                    'UPDATE notifications
                     SET is_read = 1
                     WHERE order_id = ?
                       AND is_read = 0
                       AND type IN (?, ?)'
                )->execute([$orderId, "process_red_alert:$sNo", "process_due:$sNo"]);
            }
        } catch (Throwable $e) {
            // Ignore
        }
    }

    $summary = summarizeOrderAllJobsProgressPhp($pdo, $orderId, false);

    $pdo->prepare(
        'UPDATE orders
         SET current_stage = ?,
             current_stage_name = ?,
             assigned_production_user_id = COALESCE(assigned_production_user_id, ?)
         WHERE id = ?'
    )->execute([
        $summary['stage_number'],
        $summary['stage_name'],
        $userId,
        $orderId,
    ]);

    $stepLabel = (string)$row['process_name'];
    $parts = [];
    if ($updatePlanning && $newPlan !== '') {
        $parts[] = "Plan: $newPlan";
    }
    if ($isReverting) {
        $parts[] = "Reverted to Pending (Reason: $newRevertReason)";
    } elseif ($updateActual && $newActual !== '') {
        $parts[] = "Done: $newActual";
    } elseif ($updateActual && $newActual === '') {
        $parts[] = 'Cleared to Pending';
    }
    if ($newNotes && !$isReverting) {
        $parts[] = $newNotes;
    }
    $histNote = "Row $sNo ($stepLabel)" . (!empty($parts) ? ' — ' . implode(' • ', $parts) : ' updated');

    $pdo->prepare(
        'INSERT INTO order_stage_history (order_id, stage_number, stage_name, updated_by, notes, is_blocker)
         VALUES (?, ?, ?, ?, ?, 0)'
    )->execute([
        $orderId,
        $summary['stage_number'],
        "$sNo. $stepLabel",
        $userId,
        $histNote,
    ]);

    return $summary;
}

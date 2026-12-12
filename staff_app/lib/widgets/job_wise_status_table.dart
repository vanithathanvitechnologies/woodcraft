import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../screens/sales/order_form_helpers.dart';
import 'ui_kit.dart';

/// Compact job-wise table rendered inside Order Cards showing
/// each job's Pending steps status and Last Update timestamp/step.
class JobWiseStatusTable extends StatelessWidget {
  final Map<String, dynamic> order;

  const JobWiseStatusTable({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final jobs = OrderFormHelpers.normalizeOrderJobs(order);
    if (jobs.isEmpty) return const SizedBox.shrink();

    final orderDoneSteps = int.tryParse('${order['process_done_count']}') ?? 0;
    final orderLastAt = order['last_progress_at'] ?? order['updated_at'];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF9F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2.3),
          1: FlexColumnWidth(2.0),
          2: FlexColumnWidth(2.0),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: AppTheme.border.withValues(alpha: 0.75), width: 0.8),
          verticalInside: BorderSide(color: AppTheme.border.withValues(alpha: 0.55), width: 0.8),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF3EAE0)),
            children: [
              _headerCell('Job'),
              _headerCell('Pending'),
              _headerCell('Last Update'),
            ],
          ),
          ...jobs.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final job = entry.value;
            final jobIndex = int.tryParse('${job['job_index']}') ?? idx;
            final cat = (job['woodwork_category'] ?? order['woodwork_category'] ?? 'Job').toString().trim();
            final w = '${job['width_inches'] ?? order['width_inches'] ?? '-'}';
            final h = '${job['height_inches'] ?? order['height_inches'] ?? '-'}';
            final qty = int.tryParse('${job['quantity'] ?? order['quantity'] ?? 1}') ?? 1;
            final wood = (job['wood_species'] ?? order['wood_species'] ?? '').toString().trim();

            final totalSteps = int.tryParse('${job['total_steps']}') ?? 31;
            final doneSteps = int.tryParse('${job['done_steps']}') ?? (jobs.length == 1 ? orderDoneSteps : 0);
            final pendingSteps = int.tryParse('${job['pending_steps']}') ?? (totalSteps - doneSteps).clamp(0, totalSteps);
            final redAlertCount = int.tryParse('${job['red_alert_count']}') ?? 0;
            final nextPending = (job['next_pending_step'] ?? '').toString().trim();

            final lastStep = (job['last_update_step'] ?? '').toString().trim();
            final lastStatus = (job['last_update_status'] ?? '').toString().trim();
            final rawLastAt = job['last_update_at'] ?? job['updated_at'] ?? orderLastAt;
            final lastAtText = UiKit.formatDateTime(rawLastAt);

            final bool isAllDone = pendingSteps == 0;
            final Color pendingBg = isAllDone
                ? AppTheme.success.withValues(alpha: 0.12)
                : (redAlertCount > 0
                    ? AppTheme.danger.withValues(alpha: 0.12)
                    : AppTheme.warning.withValues(alpha: 0.14));
            final Color pendingFg = isAllDone
                ? AppTheme.success
                : (redAlertCount > 0 ? AppTheme.danger : const Color(0xFF9A5B00));

            final Color statusColor = lastStatus == 'Done'
                ? AppTheme.success
                : (lastStatus == 'Reverted'
                    ? AppTheme.danger
                    : (lastStatus == 'Scheduled' ? AppTheme.info : AppTheme.textMuted));

            return TableRow(
              decoration: BoxDecoration(
                color: entry.key.isEven ? Colors.white : const Color(0xFFFAF6F0),
              ),
              children: [
                // Column 1: Job Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Job $jobIndex • $cat',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.woodDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$w"×$h" • Qty $qty${wood.isNotEmpty ? ' • $wood' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),

                // Column 2: Pending Status
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: pendingBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isAllDone
                              ? 'Completed ($doneSteps/$totalSteps)'
                              : (redAlertCount > 0
                                  ? '$pendingSteps Pending • $redAlertCount Alert'
                                  : '$pendingSteps Pending ($doneSteps/$totalSteps)'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: pendingFg,
                          ),
                        ),
                      ),
                      if (!isAllDone && nextPending.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Next: $nextPending',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),

                // Column 3: Last Update
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (lastStep.isNotEmpty)
                        Text(
                          lastStatus.isNotEmpty ? '$lastStep ($lastStatus)' : lastStep,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        )
                      else
                        const Text(
                          'Pending start',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.update_rounded, size: 11, color: AppTheme.info),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              lastAtText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.info,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _headerCell(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppTheme.woodDark,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

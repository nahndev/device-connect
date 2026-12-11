import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../../../shared/theme/status_colors.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../bloc/print_jobs_bloc.dart';

/// The most recent print jobs and their result (spec A3); a failed job Leaneo will print again shows when, with
/// **Huỷ in lại**.
class RecentJobsSection extends StatelessWidget {
  const RecentJobsSection({super.key});

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Lệnh in gần đây',
    child: BlocConsumer<PrintJobsBloc, PrintJobsState>(
      listenWhen: (previous, current) => previous.cancelRetryResult != current.cancelRetryResult,
      listener: (context, state) {
        final errorCode = state.cancelRetryResult?.errorCode;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(errorCode == null ? 'Đã huỷ in lại.' : errorMessage(errorCode))));
      },
      builder: (context, state) => state.jobs.isEmpty
          ? const EmptyMessage(icon: Icons.receipt_long_outlined, message: 'Chưa có lệnh in nào.')
          : Column(
              children: [
                for (final (index, job) in state.jobs.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  _JobTile(job: job, isCancelling: state.cancellingJobIds.contains(job.id)),
                ],
              ],
            ),
    ),
  );
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job, required this.isCancelling});

  final PrintJob job;
  final bool isCancelling;

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final (color, label) = switch (job.status) {
      PrintJobStatus.printing => (colors.warning, 'Đang in'),
      PrintJobStatus.printed => (colors.success, 'Đã in'),
      PrintJobStatus.failed when job.isRetryScheduled => (colors.warning, 'Chờ in lại'),
      PrintJobStatus.failed => (colors.danger, 'Lỗi'),
      PrintJobStatus.cancelled => (colors.neutral, 'Đã huỷ'),
    };
    final localizations = MaterialLocalizations.of(context);
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(job.receivedAt));
    final date = localizations.formatShortDate(job.receivedAt);
    final errorCode = job.errorCode;
    final nextAttemptAt = job.nextAttemptAt;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.picture_as_pdf_outlined),
      title: Text(job.documentName),
      subtitle: Text(
        [
          [job.printerName, '$date $time', ?(errorCode == null ? null : errorMessage(errorCode))].join(' · '),
          if (job.isRetryScheduled && nextAttemptAt != null)
            'In lại lúc ${_clock(nextAttemptAt)} (lần ${job.attempt + 1}/${job.maxAttempts})',
        ].join('\n'),
      ),
      isThreeLine: job.isRetryScheduled,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (job.isRetryScheduled)
            isCancelling
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(
                    onPressed: () => context.read<PrintJobsBloc>().add(PrintJobRetryCancelled(job)),
                    child: const Text('Huỷ in lại'),
                  ),
          StatusBadge(color: color, label: label),
        ],
      ),
    );
  }

  /// HH:mm:ss: retries come 30 s apart.
  static String _clock(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }
}

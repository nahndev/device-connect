import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/errors/error_messages.dart';
import '../../../../shared/theme/status_colors.dart';
import '../../../../shared/widgets/empty_message.dart';
import '../../../../shared/widgets/section_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../bloc/print_jobs_bloc.dart';

/// The most recent print jobs and their result (spec A3).
class RecentJobsSection extends StatelessWidget {
  const RecentJobsSection({super.key});

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Lệnh in gần đây',
    child: BlocBuilder<PrintJobsBloc, PrintJobsState>(
      builder: (context, state) => state.jobs.isEmpty
          ? const EmptyMessage(icon: Icons.receipt_long_outlined, message: 'Chưa có lệnh in nào.')
          : Column(
              children: [
                for (final (index, job) in state.jobs.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  _JobTile(job: job),
                ],
              ],
            ),
    ),
  );
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job});

  final PrintJob job;

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final (color, label) = switch (job.status) {
      PrintJobStatus.printing => (colors.warning, 'Đang in'),
      PrintJobStatus.printed => (colors.success, 'Đã in'),
      PrintJobStatus.failed => (colors.danger, 'Lỗi'),
      PrintJobStatus.cancelled => (colors.neutral, 'Đã huỷ'),
    };
    final localizations = MaterialLocalizations.of(context);
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(job.receivedAt));
    final date = localizations.formatShortDate(job.receivedAt);
    final errorCode = job.errorCode;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.picture_as_pdf_outlined),
      title: Text(job.documentName),
      subtitle: Text(
        [job.printerName, '$date $time', ?(errorCode == null ? null : errorMessage(errorCode))].join(' · '),
      ),
      trailing: StatusBadge(color: color, label: label),
    );
  }
}

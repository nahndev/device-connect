import 'package:flutter/material.dart';

import '../features/connection/presentation/view/connection_panel.dart';
import '../features/diagnostics/presentation/view/connection_check_button.dart';
import '../features/print_jobs/presentation/view/recent_jobs_section.dart';
import '../features/printers/presentation/view/printers_section.dart';
import '../features/startup/presentation/view/startup_section.dart';

/// Main window once paired (spec A3).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const _wideLayoutMinWidth = 900.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Image.asset('assets/images/mark.png', height: 28),
          const SizedBox(width: 12),
          const Text('Leaneo Connect'),
        ],
      ),
    ),
    body: LayoutBuilder(
      builder: (context, constraints) {
        const gap = SizedBox.square(dimension: 16);
        final isWide = constraints.maxWidth >= _wideLayoutMinWidth;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const ConnectionPanel(actions: [ConnectionCheckButton()]),
            gap,
            const StartupSection(),
            gap,
            if (isWide)
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: PrintersSection()),
                  gap,
                  Expanded(child: RecentJobsSection()),
                ],
              )
            else ...const [PrintersSection(), gap, RecentJobsSection()],
          ],
        );
      },
    ),
  );
}

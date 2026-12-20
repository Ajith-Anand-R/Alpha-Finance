import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/app_controller.dart';
import '../labels.dart';

class ReportingPeriodPicker extends ConsumerWidget {
  const ReportingPeriodPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(reportingPeriodProvider);
    final localizations = MaterialLocalizations.of(context);
    final label = period == null ? FinanceLabel.thisMonth.of(context) :
        '${localizations.formatShortDate(period.$1)} – ${localizations.formatShortDate(period.$2)}';
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range_outlined),
          label: Text(label),
          onPressed: () async {
            final now = DateTime.now();
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(1995),
              lastDate: now,
              initialDateRange: period == null
                  ? DateTimeRange(start: DateTime(now.year, now.month), end: now)
                  : DateTimeRange(start: period.$1, end: period.$2),
            );
            if (context.mounted && range != null) {
              ref.read(reportingPeriodProvider.notifier).select((range.start, range.end));
            }
          },
        ),
        if (period != null)
          TextButton(
            onPressed: () => ref.read(reportingPeriodProvider.notifier).select(null),
            child: Text(FinanceLabel.resetPeriod.of(context)),
          ),
      ],
    );
  }
}

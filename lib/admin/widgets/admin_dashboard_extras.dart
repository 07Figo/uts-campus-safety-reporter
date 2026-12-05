import 'package:flutter/material.dart';

import '../../data/models/incident_report.dart';
import '../widgets/status_chip.dart';

/// Additional Overview sections. The reports below are fetched by the existing
/// authenticated Admin repository; review links are UI-only shortcuts.
/// No Supabase reads/writes occur inside this widget.
class AdminDashboardExtras extends StatelessWidget {
  const AdminDashboardExtras({
    super.key,
    required this.reports,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenReport,
    required this.onViewReports,
    required this.onViewFeed,
    required this.onViewModeration,
  });

  final List<IncidentReport> reports;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<IncidentReport> onOpenReport;
  final VoidCallback onViewReports;
  final VoidCallback onViewFeed;
  final VoidCallback onViewModeration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Review shortcuts', style: theme.textTheme.titleLarge),
        const SizedBox(height: 5),
        Text(
          'Go directly to publication and comment review.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final links = <Widget>[
              _ReviewShortcut(
                key: const Key('overview-feed-shortcut'),
                title: 'Campus Feed',
                subtitle: 'Review report publication',
                onTap: onViewFeed,
              ),
              _ReviewShortcut(
                key: const Key('overview-moderation-shortcut'),
                title: 'Moderation',
                subtitle: 'Review comments and staff replies',
                onTap: onViewModeration,
              ),
            ];
            if (constraints.maxWidth < 660) {
              return Column(
                children: [
                  links[0],
                  const SizedBox(height: 10),
                  links[1],
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: links[0]),
                const SizedBox(width: 14),
                Expanded(child: links[1]),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent incident reports',
                style: theme.textTheme.titleLarge,
              ),
            ),
            TextButton(
              key: const Key('overview-view-all-reports'),
              onPressed: onViewReports,
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Latest reports from the shared database.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        _RecentReports(
          reports: reports,
          loading: loading,
          error: error,
          onRetry: onRetry,
          onOpenReport: onOpenReport,
        ),
      ],
    );
  }
}

class _ReviewShortcut extends StatelessWidget {
  const _ReviewShortcut({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentReports extends StatelessWidget {
  const _RecentReports({
    required this.reports,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenReport,
  });

  final List<IncidentReport> reports;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<IncidentReport> onOpenReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget content;
    if (loading) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (error != null) {
      content = Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Text('Unable to load reports', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Please try again.', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('overview-retry'),
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    } else if (reports.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Text(
            'No incident reports yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    } else {
      final recent = reports.take(4).toList(growable: false);
      content = Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            _ReportRow(
              key: Key('overview-report-${recent[i].id}'),
              report: recent[i],
              onTap: () => onOpenReport(recent[i]),
            ),
            if (i != recent.length - 1)
              Divider(height: 1, color: scheme.outlineVariant),
          ],
        ],
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({super.key, required this.report, required this.onTap});

  final IncidentReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timestamp = formatDateTime(report.createdAt);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 480;
            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(report.category.label, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  report.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  timestamp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (compact) ...[
                  const SizedBox(height: 9),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusChip(report.status),
                  ),
                ],
              ],
            );
            return Row(
              children: [
                Expanded(child: details),
                if (!compact) ...[
                  const SizedBox(width: 12),
                  StatusChip(report.status),
                ],
                const SizedBox(width: 10),
                Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
              ],
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:team_repo/admin/widgets/admin_dashboard_extras.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';

IncidentReport sampleReport() => IncidentReport(
  id: 'report-one',
  reporterId: 'test-owner',
  category: ReportCategory.lighting,
  description: 'Corridor lighting is not working.',
  latitude: 2.3,
  longitude: 111.8,
  photoPath: null,
  status: ReportStatus.inProgress,
  createdAt: DateTime.utc(2026, 11, 20),
  updatedAt: DateTime.utc(2026, 11, 21),
);

void main() {
  Future<void> render(
    WidgetTester tester, {
    required List<IncidentReport> reports,
    bool loading = false,
    String? error,
    VoidCallback? onViewFeed,
    VoidCallback? onViewModeration,
    VoidCallback? onViewReports,
    ValueChanged<IncidentReport>? onOpenReport,
    VoidCallback? onRetry,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AdminDashboardExtras(
              reports: reports,
              loading: loading,
              error: error,
              onRetry: onRetry ?? () {},
              onOpenReport: onOpenReport ?? (_) {},
              onViewReports: onViewReports ?? () {},
              onViewFeed: onViewFeed ?? () {},
              onViewModeration: onViewModeration ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('review shortcuts are actions, not fabricated statistics',
      (tester) async {
    var feedClicks = 0;
    var moderationClicks = 0;
    await render(
      tester,
      reports: [sampleReport()],
      onViewFeed: () => feedClicks++,
      onViewModeration: () => moderationClicks++,
    );
    expect(find.text('Review shortcuts'), findsOneWidget);
    expect(find.textContaining('No review counts'), findsNothing);
    expect(find.text('Corridor lighting is not working.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('overview-feed-shortcut')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('overview-moderation-shortcut')));
    await tester.pump();
    expect(feedClicks, 1);
    expect(moderationClicks, 1);
  });

  testWidgets('recent report opens selected real repository record',
      (tester) async {
    IncidentReport? opened;
    await render(
      tester,
      reports: [sampleReport()],
      onOpenReport: (report) => opened = report,
    );
    await tester.ensureVisible(find.byKey(const Key('overview-report-report-one')));
    await tester.tap(find.byKey(const Key('overview-report-report-one')));
    expect(opened?.id, 'report-one');
  });

  testWidgets('empty and loading states remain clear', (tester) async {
    await render(tester, reports: []);
    expect(find.text('No incident reports yet'), findsOneWidget);
    await render(tester, reports: [], loading: true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('failed report load has retry action without raw errors',
      (tester) async {
    var retries = 0;
    await render(
      tester,
      reports: [],
      error: 'Sensitive API diagnostic',
      onRetry: () => retries++,
    );
    expect(find.text('Unable to load reports'), findsOneWidget);
    expect(find.textContaining('Sensitive API diagnostic'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('overview-retry')));
    await tester.tap(find.byKey(const Key('overview-retry')));
    expect(retries, 1);
  });

  testWidgets('View all switches to incident report listing', (tester) async {
    var clicks = 0;
    await render(
      tester,
      reports: [sampleReport()],
      onViewReports: () => clicks++,
    );
    await tester.ensureVisible(find.byKey(const Key('overview-view-all-reports')));
    await tester.tap(find.byKey(const Key('overview-view-all-reports')));
    expect(clicks, 1);
  });
}

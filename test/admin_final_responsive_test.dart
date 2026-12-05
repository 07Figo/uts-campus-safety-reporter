import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/admin_theme.dart';
import 'package:team_repo/admin/pages/comments_moderation_preview_page.dart';
import 'package:team_repo/admin/pages/feed_management_preview_page.dart';
import 'package:team_repo/admin/pages/report_detail_page.dart';
import 'package:team_repo/admin/widgets/admin_dashboard_extras.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/data/repositories/incident_report_repository.dart';

final _report = IncidentReport(
  id: 'responsive-fixture', reporterId: 'fixture-owner',
  category: ReportCategory.lighting,
  description: 'A corridor light needs inspection.',
  latitude: 2.3, longitude: 111.8, photoPath: null,
  status: ReportStatus.pending,
  createdAt: DateTime.utc(2026, 11, 20),
  updatedAt: DateTime.utc(2026, 11, 20),
);

class _ReadOnlyRepository implements IncidentReportRepository {
  @override
  Future<IncidentReport> fetchReport(String id) async => _report;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  for (final width in [320.0, 360.0, 390.0, 430.0, 1440.0]) {
    for (final dark in [false, true]) {
      for (final section in ['overview', 'feed', 'moderation', 'details']) {
        testWidgets('$section $width dark=$dark scrolls without overflow',
            (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final Widget page = switch (section) {
            'overview' => Scaffold(body: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: AdminDashboardExtras(
                reports: [_report], loading: false, error: null,
                onRetry: () {}, onOpenReport: (_) {}, onViewReports: () {},
                onViewFeed: () {}, onViewModeration: () {},
              ),
            )),
            'feed' => Scaffold(body: CampusFeedManagementPreviewPage(
              onReturnToReports: () {},
            )),
            'moderation' => const Scaffold(body: CommentsModerationPreviewPage()),
            _ => ReportDetailPage(
              reportId: _report.id, repository: _ReadOnlyRepository(),
            ),
          };
          await tester.pumpWidget(MaterialApp(
            theme: buildAdminTheme(dark: dark), home: page,
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (section == 'moderation') {
            final reply = find.byKey(const Key('moderation-reply-COMMENT-102'));
            await tester.scrollUntilVisible(reply, 250,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            await tester.tap(reply);
            await tester.pumpAndSettle();
            expect(find.byKey(const Key('moderation-reply-quote')), findsOneWidget);
            expect(tester.widget<FilledButton>(find.byKey(
              const Key('moderation-send-reply'),
            )).onPressed, isNull);
            expect(tester.takeException(), isNull);
            await tester.tap(find.text('Cancel'));
            await tester.pumpAndSettle();
            tester.state<ScrollableState>(find.byType(Scrollable).first)
                .position.jumpTo(0);
            await tester.pumpAndSettle();
          }
          if (section == 'moderation') {
            for (final status in ['needsReview', 'visible', 'hidden']) {
              final metric = tester.widget<Container>(find.descendant(
                of: find.byKey(Key('moderation-metric-$status')),
                matching: find.byType(Container),
              ).first);
              expect((metric.decoration! as BoxDecoration).border, isNotNull);
            }
          }
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}

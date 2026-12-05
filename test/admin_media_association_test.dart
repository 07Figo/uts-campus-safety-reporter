import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/pages/report_detail_page.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/data/repositories/incident_report_repository.dart';

class _Repo implements IncidentReportRepository {
  _Repo(this.photoPath);
  final String? photoPath;

  @override
  Future<IncidentReport> fetchReport(String id) async => IncidentReport(
    id: id,
    reporterId: 'student-a',
    category: ReportCategory.facilityDamage,
    description: 'Pipe leak near the library',
    latitude: 2.3,
    longitude: 111.8,
    photoPath: photoPath,
    status: ReportStatus.pending,
    createdAt: DateTime.utc(2026,11,20),
    updatedAt: DateTime.utc(2026,11,20),
  );

  @override
  Future<String?> photoUrl(String? path, {Duration expiresIn = const Duration(hours: 1)}) async => null;

  @override
  dynamic noSuchMethod(Invocation call) => throw UnimplementedError();
}

void main() {
  testWidgets('real report without media has no unrelated preview control or empty card', (tester) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ReportDetailPage(reportId: 'report-1', repository: _Repo(null))));
    await tester.pumpAndSettle();
    expect(find.text('Report details'), findsOneWidget);
    expect(find.text('Pipe leak near the library'), findsOneWidget);
    expect(find.text('No photo attached'), findsNothing);
    expect(find.text('Attachments'), findsNothing);
    expect(find.byTooltip('Preview sample media'), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/pages/feed_management_preview_page.dart';

void main() {
  testWidgets('Feed management keeps the review interface clean', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampusFeedManagementPreviewPage(onReturnToReports: () {}),
        ),
      ),
    );
    expect(find.text('Campus Feed'), findsOneWidget);
    expect(find.text('DEMO'), findsNothing);
    expect(find.textContaining('UI prototype'), findsNothing);
    expect(find.text('Publication review'), findsOneWidget);
    expect(find.byKey(const Key('feed-admin-search')), findsOneWidget);
  });

  testWidgets('Filter and search update the sample review list', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampusFeedManagementPreviewPage(onReturnToReports: () {}),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('feed-admin-search')), 'unknown');
    await tester.pump();
    expect(find.text('No matching reports'), findsOneWidget);
  });
}

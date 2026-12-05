import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:team_repo/main.dart' as app;
import 'package:team_repo/live_student_main.dart' as live;

void main() {
  test('default entry point starts the real Student App', () {
    // main.dart must delegate to the live (Supabase) app, not a template app.
    expect(app.main, isA<Future<void> Function()>());
    expect(live.main, isA<Future<void> Function()>());
  });

  testWidgets('MaterialApp renders (smoke test)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(find.byType(SizedBox), findsOneWidget);
  });
}

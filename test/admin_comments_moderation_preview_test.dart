import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/pages/comments_moderation_preview_page.dart';

Future<void> openModeration(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(body: CommentsModerationPreviewPage()),
    ),
  );
  await tester.pumpAndSettle();
}

// The outer ListView lazily lays out content. After a filter changes, the
// search/filter row may be outside the current viewport and therefore absent
// from the element tree. Reset the vertical scroll position before tapping it.
Future<void> scrollModerationToTop(WidgetTester tester) async {
  final outerScrollable = find.descendant(
    of: find.byKey(const Key('moderation-scroll')),
    matching: find.byType(Scrollable),
  ).first;
  tester.state<ScrollableState>(outerScrollable).position.jumpTo(0);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders staff moderation and filters the local comments',
      (tester) async {
    await openModeration(tester);
    expect(find.text('Moderation'), findsOneWidget);
    expect(find.byKey(const Key('moderation-comment-COMMENT-101')),
        findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('moderation-search')),
      'Alex T.',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-comment-COMMENT-102')),
        findsOneWidget);
    expect(find.byKey(const Key('moderation-comment-COMMENT-101')),
        findsNothing);

    await scrollModerationToTop(tester);
    await tester.enterText(find.byKey(const Key('moderation-search')), '');
    await tester.tap(find.byKey(const Key('moderation-filter-hidden')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-comment-COMMENT-104')),
        findsOneWidget);
    expect(find.byKey(const Key('moderation-comment-COMMENT-102')),
        findsNothing);
  });

  testWidgets('approving a comment requires confirmation', (tester) async {
    await openModeration(tester);
    final approve = find.byKey(const Key('moderation-approve-COMMENT-101'));
    await tester.ensureVisible(approve);
    await tester.tap(approve);
    await tester.pumpAndSettle();
    // The dialog title and confirmation button intentionally share this
    // label. Verify the dialog itself and both visible label occurrences.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Approve comment'), findsNWidgets(2));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-approve-COMMENT-101')),
        findsOneWidget);

    await tester.tap(approve);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('moderation-confirm-status')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-approve-COMMENT-101')),
        findsNothing);
  });

  testWidgets('staff replies remain local and show their author',
      (tester) async {
    await openModeration(tester);
    final reply = find.byKey(const Key('moderation-reply-COMMENT-102'));
    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();

    expect(find.text('Reply as Campus Safety Team'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('moderation-reply-input')),
      'We will inspect the area today.',
    );
    await tester.pumpAndSettle();
    final sendReply = find.byKey(const Key('moderation-send-reply'));
    expect(tester.widget<FilledButton>(sendReply).onPressed, isNotNull);
    await tester.tap(sendReply);
    await tester.pumpAndSettle();

    await scrollModerationToTop(tester);
    await tester.enterText(
      find.byKey(const Key('moderation-search')),
      'We will inspect the area today.',
    );
    await tester.pumpAndSettle();
    // A staff reply is nested inside Alex's comment, never a separate row.
    final parent = find.byKey(const Key('moderation-comment-COMMENT-102'));
    await tester.ensureVisible(parent);
    final staffReply = find.byKey(const Key('moderation-thread-reply-STAFF-201'));
    await tester.ensureVisible(staffReply);
    expect(find.byKey(const Key('moderation-comment-STAFF-201')), findsNothing);
    expect(find.descendant(
      of: staffReply,
      matching: find.text('We will inspect the area today.'),
    ), findsOneWidget);
    expect(find.descendant(
      of: staffReply,
      matching: find.text('Just now'),
    ), findsOneWidget);
    expect(find.descendant(
      of: staffReply,
      matching: find.text('Staff'),
    ), findsOneWidget);
  });

  testWidgets('cancelled staff reply does not raise controller lifecycle errors',
      (tester) async {
    await openModeration(tester);
    final reply = find.byKey(const Key('moderation-reply-COMMENT-102'));
    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('moderation-reply-COMMENT-102')),
        findsOneWidget);
  });

  testWidgets('hidden comments can be restored but not replied to',
      (tester) async {
    await openModeration(tester);
    await tester.tap(find.byKey(const Key('moderation-filter-hidden')));
    await tester.pumpAndSettle();
    final restore = find.byKey(const Key('moderation-restore-COMMENT-104'));
    await tester.ensureVisible(restore);
    expect(find.byKey(const Key('moderation-reply-COMMENT-104')),
        findsNothing);
    await tester.tap(restore);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('moderation-confirm-status')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-restore-COMMENT-104')),
        findsNothing);
    await scrollModerationToTop(tester);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    final search = find.byKey(const Key('moderation-search'));
    await tester.enterText(search, 'Sample account');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-reply-COMMENT-104')),
        findsOneWidget);
  });
  // v2.1.3: pending comments must not be replied to or receive public Helpful.
  testWidgets('pending comments cannot receive replies or public Helpful',
      (tester) async {
    await openModeration(tester);
    expect(find.byKey(const Key('moderation-reply-COMMENT-101')), findsNothing);
    expect(find.byKey(const Key('moderation-approve-COMMENT-101')),
        findsOneWidget);
    expect(find.byKey(const Key('moderation-hide-COMMENT-101')),
        findsOneWidget);
    expect(find.text('Helpful · 2'), findsNothing);

    final approve = find.byKey(const Key('moderation-approve-COMMENT-101'));
    await tester.ensureVisible(approve);
    await tester.tap(approve);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('moderation-confirm-status')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-reply-COMMENT-101')),
        findsOneWidget);
  });

  testWidgets('metric counts are read-only; filter chips remain interactive',
      (tester) async {
    await openModeration(tester);
    final stat = find.byKey(const Key('moderation-metric-needsReview'));
    expect(stat, findsOneWidget);
    expect(find.descendant(of: stat, matching: find.byType(OutlinedButton)),
        findsNothing);
    await tester.tap(find.byKey(const Key('moderation-filter-hidden')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('moderation-comment-COMMENT-104')),
        findsOneWidget);
    expect(find.byKey(const Key('moderation-comment-COMMENT-101')),
        findsNothing);
  });

  testWidgets('reply dialog quotes original text and disables blank replies',
      (tester) async {
    await openModeration(tester);
    final reply = find.byKey(const Key('moderation-reply-COMMENT-102'));
    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();

    final quote = find.byKey(const Key('moderation-reply-quote'));
    expect(quote, findsOneWidget);
    expect(find.descendant(
      of: quote,
      matching: find.text('Replying to Alex T.'),
    ), findsOneWidget);
    expect(find.descendant(
      of: quote,
      matching: find.text('I noticed water on the floor this morning as well.'),
    ), findsOneWidget);

    final submit = find.byKey(const Key('moderation-send-reply'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('moderation-reply-input')), '   ');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('moderation-reply-input')), 'Thanks, we will check.');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
  });

  testWidgets('existing staff reply stays nested under its student comment',
      (tester) async {
    await openModeration(tester);
    await tester.enterText(
      find.byKey(const Key('moderation-search')),
      'Maintenance has been informed.',
    );
    await tester.pumpAndSettle();
    final parent = find.byKey(const Key('moderation-comment-COMMENT-102'));
    await tester.ensureVisible(parent);
    final staffReply = find.byKey(const Key('moderation-thread-reply-COMMENT-103'));
    await tester.ensureVisible(staffReply);
    expect(find.descendant(
      of: staffReply,
      matching: find.text('Thank you for the update. Maintenance has been informed.'),
    ), findsOneWidget);
    expect(find.byKey(const Key('moderation-comment-COMMENT-103')), findsNothing);
    expect(find.byKey(const Key('moderation-reply-COMMENT-103')), findsNothing);
  });
}

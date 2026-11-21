import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/widgets/report_media_gallery.dart';
import 'package:team_repo/admin/pages/admin_media_sample_page.dart';

void main() {
  Widget page(Widget child) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(child: child),
    ),
  );

  testWidgets('no attachments has a compact message', (tester) async {
    await tester.pumpWidget(page(
      const ReportMediaGallery(items: [], emptyMessage: 'No attachments'),
    ));
    expect(find.text('No attachments'), findsOneWidget);
    expect(find.byKey(const Key('admin-media-sample-photo-1')), findsNothing);
  });

  testWidgets('one authorised photo does not create a video', (tester) async {
    await tester.pumpWidget(page(const ReportMediaGallery(items: [
      ReportMediaItem.assetPhoto(
        id: 'live-photo',
        label: 'Attached photo',
        source: 'assets/demo/corridor-light.jpg',
      ),
    ])));
    expect(find.text('1 photo · 0 videos'), findsOneWidget);
    expect(find.byKey(const Key('admin-media-live-photo')), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline_rounded), findsNothing);
  });

  testWidgets('sample gallery contains three photos and one video',
      (tester) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page(const ReportMediaGallery(
      items: AdminMediaSamplePage.items,
    )));
    expect(find.text('3 photos · 1 video'), findsOneWidget);
    for (final id in [
      'sample-photo-1',
      'sample-photo-2',
      'sample-photo-3',
      'sample-video-1',
    ]) {
      expect(find.byKey(Key('admin-media-$id')), findsOneWidget);
    }
  });

  testWidgets('tapping photo opens and closes fullscreen viewer',
      (tester) async {
    await tester.pumpWidget(page(const ReportMediaGallery(items: [
      ReportMediaItem.assetPhoto(
        id: 'photo-1',
        label: 'Photo 1',
        source: 'assets/demo/corridor-light.jpg',
      ),
    ])));
    await tester.tap(find.byKey(const Key('admin-media-photo-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-photo-lightbox')), findsOneWidget);
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-photo-lightbox')), findsNothing);
  });
}

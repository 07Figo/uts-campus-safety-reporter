import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/widgets/report_media_gallery.dart';
import 'package:team_repo/admin/pages/admin_media_sample_page.dart';

void main() {
  testWidgets('video tile uses its own attached cover and remains playable', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ReportMediaGallery(items: AdminMediaSamplePage.items)),
    ));
    final video = find.byKey(const Key('admin-media-sample-video-1'));
    expect(video, findsOneWidget);
    final image = find.descendant(of: video, matching: find.byType(Image));
    expect(image, findsOneWidget);
    final poster = tester.widget<Image>(image);
    expect(poster.image, const AssetImage('assets/demo/admin_media_sample_poster.jpg'));
    expect(find.descendant(
      of: video,
      matching: find.byIcon(Icons.play_circle_outline_rounded),
    ), findsOneWidget);
  });

  testWidgets('photo-only gallery does not create a video cover', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: ReportMediaGallery(items: [
        ReportMediaItem.assetPhoto(id: 'one', label: 'Photo', source: 'assets/demo/corridor-light.jpg'),
      ])),
    ));
    expect(find.text('1 photo · 0 videos'), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline_rounded), findsNothing);
  });
}

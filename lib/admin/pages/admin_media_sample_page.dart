import 'package:flutter/material.dart';

import '../widgets/report_media_gallery.dart';

/// Standalone UI test route. This does not read or write submitted reports.
class AdminMediaSamplePage extends StatelessWidget {
  const AdminMediaSamplePage({super.key});

  static const items = <ReportMediaItem>[
    ReportMediaItem.assetPhoto(
      id: 'sample-photo-1',
      label: 'Corridor view',
      source: 'assets/demo/corridor-light.jpg',
    ),
    ReportMediaItem.assetPhoto(
      id: 'sample-photo-2',
      label: 'Side view',
      source: 'assets/demo/corridor-side.jpg',
    ),
    ReportMediaItem.assetPhoto(
      id: 'sample-photo-3',
      label: 'Lighting fixture',
      source: 'assets/demo/corridor-fixture.jpg',
    ),
    ReportMediaItem.assetVideo(
      id: 'sample-video-1',
      label: 'Corridor lighting illustration',
      source: 'assets/demo/admin_media_sample.mp4',
      thumbnailSource: 'assets/demo/admin_media_sample_poster.jpg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sample report attachments')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Corridor lighting',
                      style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text('Example incident · corridor lights intermittently fail',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 5),
                  Text('Illustrative media for layout testing only. These files are not from a submitted report.',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 22),
                  const ReportMediaGallery(items: items),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

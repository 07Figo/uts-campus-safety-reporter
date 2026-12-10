import 'package:flutter/material.dart';

import 'preview_theme.dart';

class DemoReportPhoto {
  const DemoReportPhoto(this.asset, this.label)
      : isNetwork = false,
        isVideo = false;

  /// A real report photo from Supabase Storage. [url] is a short-lived signed
  /// URL; the same thumbnail strip and full-screen viewer are reused.
  const DemoReportPhoto.network(String url, this.label)
      : asset = url,
        isNetwork = true,
        isVideo = false;

  /// Video attachment from Supabase Storage.
  const DemoReportPhoto.video(String url, this.label)
      : asset = url,
        isNetwork = true,
        isVideo = true;

  /// Asset path for demo photos, or the signed URL for real photos/video.
  final String asset;
  final String label;
  final bool isNetwork;
  final bool isVideo;

  static const samples = [
    DemoReportPhoto('assets/demo/corridor-light.jpg', 'Corridor'),
    DemoReportPhoto('assets/demo/corridor-side.jpg', 'Walkway crop'),
    DemoReportPhoto('assets/demo/corridor-fixture.jpg', 'Ceiling lights crop'),
  ];

  Image image({BoxFit fit = BoxFit.cover}) => isNetwork
      ? Image.network(
    asset,
    fit: fit,
    semanticLabel: 'Report photo: $label',
    errorBuilder: (context, error, stackTrace) =>
    const Center(child: Icon(Icons.broken_image_outlined)),
  )
      : Image.asset(asset, fit: fit, semanticLabel: 'Demo photo: $label');
}

class DemoPhotoStrip extends StatelessWidget {
  const DemoPhotoStrip({
    super.key,
    required this.photos,
    this.onOpen,
    this.onRemove,
  });

  final List<DemoReportPhoto> photos;
  final ValueChanged<DemoReportPhoto>? onOpen;
  final ValueChanged<DemoReportPhoto>? onRemove;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final tileSize = ((screenWidth - 84) / 3).clamp(92.0, 125.0);

    return SizedBox(
      height: tileSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final item = photos[index];
          return SizedBox(
            width: tileSize,
            height: tileSize,
            child: Material(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: AdaptivePalette.border),
              ),
              borderOnForeground: true,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (item.isVideo)
                    Container(
                      color: const Color(0xFF141B29),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Video',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    item.image(),
                  if (onOpen != null)
                    Semantics(
                      button: true,
                      label: item.isVideo
                          ? 'Play attached video'
                          : 'Enlarge photo: ${item.label}',
                      child: InkWell(
                        key: item.isVideo
                            ? const Key('live-report-video')
                            : ValueKey('open-${item.asset}'),
                        onTap: () => onOpen!(item),
                      ),
                    ),
                  if (onRemove != null)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        tooltip: 'Remove ${item.label}',
                        onPressed: () => onRemove!(item),
                        iconSize: 16,
                        icon: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AdaptivePalette.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: Icon(
                              Icons.close,
                              color: AdaptivePalette.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

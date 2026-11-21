import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

enum ReportMediaType { photo, video }

/// The caller must resolve private Storage paths to short-lived signed URLs.
/// This component never fetches Storage objects or exposes report metadata.
class ReportMediaItem {
  const ReportMediaItem({
    required this.id,
    required this.label,
    required this.source,
    required this.type,
    required this.isAsset,
    this.thumbnailSource,
  });

  final String id;
  final String label;
  final String source;
  final ReportMediaType type;
  final bool isAsset;
  final String? thumbnailSource;

  const ReportMediaItem.assetPhoto({
    required this.id,
    required this.label,
    required this.source,
  }) : type = ReportMediaType.photo,
       isAsset = true,
       thumbnailSource = null;

  const ReportMediaItem.signedPhoto({
    required this.id,
    required this.label,
    required this.source,
  }) : type = ReportMediaType.photo,
       isAsset = false,
       thumbnailSource = null;

  const ReportMediaItem.assetVideo({
    required this.id,
    required this.label,
    required this.source,
    this.thumbnailSource,
  }) : type = ReportMediaType.video,
       isAsset = true;

  const ReportMediaItem.signedVideo({
    required this.id,
    required this.label,
    required this.source,
    this.thumbnailSource,
  }) : type = ReportMediaType.video,
       isAsset = false;
}

/// Reusable presentation layer. Only caller-provided attachments are shown.
/// It deliberately does NOT infer more media from the current single photo_path.
class ReportMediaGallery extends StatelessWidget {
  const ReportMediaGallery({
    super.key,
    required this.items,
    this.emptyMessage = 'No attachments',
  });

  final List<ReportMediaItem> items;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photos = items.where((e) => e.type == ReportMediaType.photo).length;
    final videos = items.where((e) => e.type == ReportMediaType.video).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attachments', style: theme.textTheme.titleMedium),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '$photos ${photos == 1 ? 'photo' : 'photos'} · '
                '$videos ${videos == 1 ? 'video' : 'videos'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth;
                  final tileWidth = maxWidth < 320
                      ? maxWidth
                      : maxWidth < 510
                          ? (maxWidth - 10) / 2
                          : 152.0;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: tileWidth,
                          child: _MediaTile(
                            item: item,
                            onTap: () {
                              if (item.type == ReportMediaType.photo) {
                                _openPhoto(context, item);
                              } else {
                                _openVideo(context, item);
                              }
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ] else ...[
              const SizedBox(height: 10),
              Text(
                emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openPhoto(BuildContext context, ReportMediaItem item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        key: const Key('admin-photo-lightbox'),
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100, maxHeight: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(item.label,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    IconButton(
                      tooltip: 'Close photo',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.7,
                  maxScale: 4,
                  child: Center(child: _photo(item, BoxFit.contain)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  void _openVideo(BuildContext context, ReportMediaItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _VideoViewer(item: item),
      ),
    );
  }
}

Widget _photo(ReportMediaItem item, BoxFit fit) {
  Widget unavailable(BuildContext context) => Center(
    child: Text(
      'Photo unavailable',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
  return item.isAsset
      ? Image.asset(item.source, fit: fit, errorBuilder: (c, e, s) => unavailable(c))
      : Image.network(
          item.source,
          fit: fit,
          loadingBuilder: (c, child, progress) => progress == null
              ? child
              : const Center(child: CircularProgressIndicator()),
          errorBuilder: (c, e, s) => unavailable(c),
        );
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.item, required this.onTap});

  final ReportMediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isVideo = item.type == ReportMediaType.video;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(15),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('admin-media-${item.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 104,
              child: isVideo
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.thumbnailSource != null)
                          item.isAsset
                              ? Image.asset(
                                  item.thumbnailSource!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      ColoredBox(color: scheme.primaryContainer),
                                )
                              : Image.network(
                                  item.thumbnailSource!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      ColoredBox(color: scheme.primaryContainer),
                                )
                        else
                          ColoredBox(color: scheme.primaryContainer),
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.20),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_outline_rounded,
                              color: Colors.white,
                              size: 42,
                            ),
                          ),
                        ),
                      ],
                    )
                  : _photo(item, BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                children: [
                  Icon(isVideo ? Icons.videocam_outlined : Icons.image_outlined,
                      size: 16, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoViewer extends StatefulWidget {
  const _VideoViewer({required this.item});
  final ReportMediaItem item;

  @override
  State<_VideoViewer> createState() => _VideoViewerState();
}

class _VideoViewerState extends State<_VideoViewer> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialize;

  @override
  void initState() {
    super.initState();
    _controller = widget.item.isAsset
        ? VideoPlayerController.asset(widget.item.source)
        : VideoPlayerController.networkUrl(Uri.parse(widget.item.source));
    _initialize = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.label)),
      body: FutureBuilder<void>(
        future: _initialize,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to play this video.'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: AspectRatio(
                aspectRatio: _controller.value.aspectRatio > 0
                    ? _controller.value.aspectRatio
                    : 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Colors.black,
                      child: VideoPlayer(_controller),
                    ),
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: _controller,
                      builder: (context, value, child) => Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const Key('admin-video-toggle'),
                          onTap: () async {
                            if (value.isPlaying) {
                              await _controller.pause();
                            } else {
                              if (value.duration > Duration.zero &&
                                  value.position >= value.duration) {
                                await _controller.seekTo(Duration.zero);
                              }
                              await _controller.play();
                            }
                          },
                          child: Center(
                            child: Tooltip(
                              message: value.isPlaying ? 'Pause' : 'Play',
                              child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.52),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.75),
                                      ),
                                    ),
                                    child: Icon(
                                      value.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

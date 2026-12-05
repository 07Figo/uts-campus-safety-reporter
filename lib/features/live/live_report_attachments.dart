import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/incident_report.dart';
import '../../data/models/report_attachment.dart';
import '../../data/repositories/incident_report_repository.dart';
import '../../data/repositories/repository_exception.dart';
import '../../preview/demo_report_photos.dart';
import '../../preview/preview_theme.dart';

/// Loads a real report's photos/video (private Storage, signed URLs) and hands
/// the photos to [photosBuilder] so the existing photo strip/viewer is reused.
class LiveReportAttachments extends StatefulWidget {
  const LiveReportAttachments({
    super.key,
    required this.report,
    required this.repository,
    required this.photosBuilder,
  });

  final IncidentReport report;
  final IncidentReportRepository repository;
  final Widget Function(List<DemoReportPhoto> photos) photosBuilder;

  @override
  State<LiveReportAttachments> createState() => _LiveReportAttachmentsState();
}

class _LiveReportAttachmentsState extends State<LiveReportAttachments> {
  late Future<({List<DemoReportPhoto> photos, String? videoUrl})> _media = _load();

  Future<({List<DemoReportPhoto> photos, String? videoUrl})> _load() async {
    List<ReportAttachment> attachments;
    try {
      attachments = await widget.repository.fetchAttachments(widget.report.id);
    } on RepositoryException {
      rethrow; // network/permission problem: show Retry
    } catch (_) {
      attachments = const []; // attachments unavailable: fall back to photo_path
    }
    final photos = <DemoReportPhoto>[];
    String? videoUrl;
    for (final a in attachments) {
      final url = await widget.repository.attachmentUrl(a);
      if (a.kind == AttachmentKind.photo) {
        photos.add(DemoReportPhoto.network(url, 'Photo ${a.position + 1}'));
      } else {
        videoUrl = url;
      }
    }
    // Reports created before multi-media support only have photo_path.
    if (attachments.isEmpty && (widget.report.photoPath ?? '').isNotEmpty) {
      final url = await widget.repository.photoUrl(widget.report.photoPath);
      if (url != null) photos.add(DemoReportPhoto.network(url, 'Photo 1'));
    }
    return (photos: photos, videoUrl: videoUrl);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _media,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  'Photos could not be loaded.',
                  style: TextStyle(color: AdaptivePalette.muted, fontSize: 13.5),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _media = _load()),
                child: const Text('Retry'),
              ),
            ],
          );
        }
        final media = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.photosBuilder(media.photos),
            if (media.videoUrl != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('live-report-video'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => NetworkVideoDialog(url: media.videoUrl!),
                ),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('Play attached video'),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Plays a signed-URL video in a dialog (web and Android).
class NetworkVideoDialog extends StatefulWidget {
  const NetworkVideoDialog({super.key, required this.url});
  final String url;

  @override
  State<NetworkVideoDialog> createState() => _NetworkVideoDialogState();
}

class _NetworkVideoDialogState extends State<NetworkVideoDialog> {
  late final VideoPlayerController _controller =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
  late final Future<void> _ready = _controller.initialize().then((_) => _controller.play());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: 'Close video',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
          FutureBuilder(
            future: _ready,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Video could not be played.'),
                );
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                );
              }
              return AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: GestureDetector(
                  onTap: () => setState(() => _controller.value.isPlaying
                      ? _controller.pause()
                      : _controller.play()),
                  child: VideoPlayer(_controller),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

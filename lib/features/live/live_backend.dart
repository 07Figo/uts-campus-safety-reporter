import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/incident_report.dart';
import '../../data/models/report_attachment.dart';
import '../../data/models/report_category.dart';
import '../../data/repositories/comment_repository.dart';
import '../../data/repositories/feed_repository.dart';
import '../../data/repositories/incident_report_repository.dart';
import '../../data/repositories/notification_repository.dart';
import 'campus_areas.dart';
import 'device_location.dart';
import 'location_picker_sheet.dart';

/// Everything a page needs to read/write real data. Passed down from the live
/// entry point; when it is null, pages keep their original demo behaviour.
class LiveBackend {
  LiveBackend({
    IncidentReportRepository? reports,
    FeedRepository? feed,
    CommentRepository? comments,
    NotificationRepository? notifications,
    this.campusAreas = kCampusAreas,
    Future<GeoPoint> Function()? locate,
    Future<GeoPoint?> Function(BuildContext, {GeoPoint? initial})? pickOnMap,
  })  : reports = reports ?? IncidentReportRepository(),
        feed = feed ?? FeedRepository(),
        comments = comments ?? CommentRepository(),
        notifications = notifications ?? NotificationRepository(),
        locate = locate ?? currentDeviceLocation,
        pickOnMap = pickOnMap ?? showLocationPickerSheet;

  final IncidentReportRepository reports;
  final FeedRepository feed;
  final CommentRepository comments;
  final NotificationRepository notifications;
  final List<String> campusAreas;
  final Future<GeoPoint> Function() locate;
  final Future<GeoPoint?> Function(BuildContext, {GeoPoint? initial}) pickOnMap;

  /// Submits the "Report an Issue" form: uploads photos/video, creates the
  /// report and its attachments. Returns the saved report (with Report ID).
  Future<IncidentReport> submitReport(LiveReportInput input) async {
    final photos = <MediaUpload>[
      for (final file in input.photos)
        MediaUpload(bytes: await file.readAsBytes(), extension: mediaExtension(file)),
    ];
    final video = input.video == null
        ? null
        : MediaUpload(
            bytes: await input.video!.readAsBytes(),
            extension: mediaExtension(input.video!),
          );
    return reports.createReportWithMedia(
      NewIncidentReport(
        category: input.category,
        description: input.description,
        campusArea: input.campusArea,
        locationDetail: input.locationDetail,
        latitude: input.location?.latitude,
        longitude: input.location?.longitude,
        locationSource: input.location == null
            ? LocationSource.none
            : (input.fromMap ? LocationSource.map : LocationSource.gps),
      ),
      photos: photos,
      video: video,
    );
  }
}

/// What the form collected.
class LiveReportInput {
  const LiveReportInput({
    required this.category,
    required this.description,
    required this.campusArea,
    this.locationDetail,
    this.location,
    this.fromMap = false,
    this.photos = const [],
    this.video,
  });

  final ReportCategory category;
  final String description;
  final String campusArea;
  final String? locationDetail;
  final GeoPoint? location;
  final bool fromMap;
  final List<XFile> photos;
  final XFile? video;
}

/// File extension for upload: from the file name, else from its MIME type.
String mediaExtension(XFile file) {
  final name = file.name.toLowerCase();
  final dot = name.lastIndexOf('.');
  if (dot >= 0 && dot < name.length - 1) return name.substring(dot + 1);
  return switch (file.mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'video/quicktime' => 'mov',
    'video/webm' => 'webm',
    'video/mp4' => 'mp4',
    _ => 'jpg',
  };
}

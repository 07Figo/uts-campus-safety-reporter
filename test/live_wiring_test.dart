// Member 4: live (Supabase) wiring. Mapping between backend models and the
// existing UI models. No network calls.
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:team_repo/data/models/app_notification.dart';
import 'package:team_repo/data/models/feed_item.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/features/live/campus_areas.dart';
import 'package:team_repo/features/live/live_backend.dart';
import 'package:team_repo/features/live/live_notifications_page.dart';
import 'package:team_repo/features/reports/domain/report_record.dart' as ui;
import 'package:team_repo/preview/campus_feed_ui.dart';
import 'package:team_repo/preview/demo_data.dart' as demo;
import 'package:team_repo/preview/notifications_ui.dart';

FeedItem item(ReportCategory category) => FeedItem(
      id: 'uuid-1',
      reportCode: 'CSR-2026-0007',
      category: category,
      campusArea: 'Library',
      locationDetail: 'Level 2',
      description: 'Light flickering',
      status: ReportStatus.inProgress,
      createdAt: DateTime.utc(2026, 12, 1),
      noticedCount: 3,
      noticedByMe: true,
      commentCount: 2,
      isMine: false,
    );

void main() {
  test('Feed item maps to the existing Feed card', () {
    final card = feedItemToCard(item(ReportCategory.lighting));
    expect(card.id, 'uuid-1');
    expect(card.title, 'Lighting');
    expect(card.location, 'Library · Level 2');
    expect(card.status, demo.ReportStatus.inProgress);
  });

  test('Feed filter chips cover every database category', () {
    for (final c in ReportCategory.values) {
      final groups = ['Safety', 'Facilities', 'Maintenance']
          .where((f) => feedItemMatchesFilter(item(c), f));
      expect(groups.length, 1, reason: '$c must belong to exactly one chip');
    }
    expect(feedItemMatchesFilter(item(ReportCategory.other), 'All'), isTrue);
  });

  test('Database notification maps to the Notifications screen record', () {
    final r = toNotificationRecord(AppNotification(
      id: 'n1',
      reportId: 'uuid-1',
      kind: NotificationKind.resolved,
      title: 'Report resolved',
      message: 'Your Lighting report (CSR-2026-0007) is now marked as Resolved.',
      isRead: false,
      createdAt: DateTime.utc(2026, 12, 3, 4),
    ));
    expect(r.kind, CampusNotificationKind.resolved);
    expect(r.isRead, isFalse);
    expect(r.dateLabel, contains('Dec 2026'));
  });

  test('Upload extension comes from the file name, else the MIME type', () {
    // (On mobile/desktop XFile.name comes from the path.)
    expect(mediaExtension(XFile('/tmp/IMG_1.JPG')), 'jpg');
    expect(mediaExtension(XFile('/tmp/clip.mov')), 'mov');
    expect(mediaExtension(XFile('/tmp/blob', mimeType: 'image/png')), 'png');
    expect(mediaExtension(XFile('/tmp/blob', mimeType: 'video/mp4')), 'mp4');
  });

  test('Report ID is shown instead of the database id', () {
    final record = ui.ReportRecord(
      id: 'uuid-1',
      title: 't',
      category: 'c',
      location: 'l',
      description: 'd',
      status: ui.ReportStatus.pending,
      createdAt: DateTime(2026),
      reference: 'CSR-2026-0007',
    );
    expect(record.displayId, 'CSR-2026-0007');
  });

  test('Campus Area list is non-empty, unique and fits the 80-char rule', () {
    expect(kCampusAreas, isNotEmpty);
    expect(kCampusAreas.toSet().length, kCampusAreas.length);
    expect(kCampusAreas.every((a) => a.trim().isNotEmpty && a.length <= 80), isTrue);
  });
}

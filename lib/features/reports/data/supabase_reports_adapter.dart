import '../../../data/repositories/incident_report_repository.dart';
import '../../../data/models/incident_report.dart';
import '../../../data/models/report_status.dart' as db;
import '../domain/report_record.dart' as ui;
import '../domain/reports_repository.dart';

class SupabaseReportsAdapter implements ReportsRepository {
  SupabaseReportsAdapter(this._repository);

  final IncidentReportRepository _repository;

  @override
  Future<List<ui.ReportRecord>> fetchMyReports() async {
    final reports = await _repository.fetchMyReports();

    return reports.map(toRecord).toList(growable: false);
  }

  static ui.ReportRecord toRecord(IncidentReport report) {
    return ui.ReportRecord(
      id: report.id,
      title: report.category.label,
      category: report.category.label,
      // Coordinates are optional since migration 0004 (text-only location).
      location: report.hasCoordinates
          ? '${report.latitude!.toStringAsFixed(5)}, '
              '${report.longitude!.toStringAsFixed(5)}'
          : report.locationLabel,
      description: report.description,
      status: switch (report.status) {
        db.ReportStatus.pending => ui.ReportStatus.pending,
        db.ReportStatus.inProgress => ui.ReportStatus.inProgress,
        db.ReportStatus.resolved => ui.ReportStatus.resolved,
      },
      createdAt: report.createdAt,
      reference: report.reportCode,
    );
  }
}

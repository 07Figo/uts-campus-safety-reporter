import 'package:flutter/material.dart';

import '../../data/models/incident_report.dart';
import '../../data/models/report_category.dart';
import '../../data/repositories/admin_moderation_repository.dart';
import '../../data/repositories/repository_exception.dart';

String _feedDate(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = value.toLocal();
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// A presentation-only moderation prototype.
///
/// Records below are fictional. This screen never reads from, or writes to,
/// Supabase. Real publication decisions require Member 4's approved privacy,
/// publication, audit and RLS contracts.
class CampusFeedManagementPreviewPage extends StatefulWidget {
  const CampusFeedManagementPreviewPage({
    super.key,
    required this.onReturnToReports,
    this.repository,
  });

  final VoidCallback onReturnToReports;

  /// Live mode: real reports and Feed decisions (Supabase, audit-logged).
  /// Null keeps the fictional preview records.
  final AdminModerationRepository? repository;

  @override
  State<CampusFeedManagementPreviewPage> createState() =>
      _CampusFeedManagementPreviewPageState();
}

enum _PublicationState { awaitingReview, published, hidden }

extension _PublicationStateText on _PublicationState {
  String get label => switch (this) {
    _PublicationState.awaitingReview => 'Awaiting review',
    _PublicationState.published => 'Published',
    _PublicationState.hidden => 'Hidden',
  };
}

class _SampleFeedItem {
  const _SampleFeedItem({
    required this.id,
    required this.category,
    required this.description,
    required this.area,
    required this.reportStatus,
    required this.submittedAt,
    required this.publication,
    this.requiresCarefulReview = false,
    this.dbId,
  });

  /// Shown Report ID (e.g. CSR-2026-0001 live, SAMPLE-101 in the preview).
  final String id;

  /// Live only: database id used to save the decision.
  final String? dbId;
  final String category;
  final String description;
  final String area;
  final String reportStatus;
  final String submittedAt;
  final _PublicationState publication;
  final bool requiresCarefulReview;

  _SampleFeedItem withPublication(_PublicationState value) => _SampleFeedItem(
    id: id,
    category: category,
    description: description,
    area: area,
    reportStatus: reportStatus,
    submittedAt: submittedAt,
    publication: value,
    requiresCarefulReview: requiresCarefulReview,
    dbId: dbId,
  );

  /// Live report -> review card.
  factory _SampleFeedItem.fromReport(IncidentReport r) => _SampleFeedItem(
    id: r.displayId,
    dbId: r.id,
    category: r.category.label,
    description: r.description,
    area: r.locationLabel,
    reportStatus: r.status.label,
    submittedAt: _feedDate(r.createdAt),
    publication: switch (r.feedStatus) {
      FeedStatus.awaitingReview => _PublicationState.awaitingReview,
      FeedStatus.published => _PublicationState.published,
      FeedStatus.hidden => _PublicationState.hidden,
    },
    // Sensitive category: the review dialog asks for an extra privacy check.
    requiresCarefulReview: r.category == ReportCategory.suspiciousActivity,
  );
}

class _CampusFeedManagementPreviewPageState
    extends State<CampusFeedManagementPreviewPage> {
  final _search = TextEditingController();
  _PublicationState? _filter;
  bool get _live => widget.repository != null;
  bool _loading = false;
  String? _loadError;

  late final List<_SampleFeedItem> _items = _live ? <_SampleFeedItem>[] : [
    const _SampleFeedItem(
      id: 'SAMPLE-101',
      category: 'Lighting',
      description: 'Several corridor lights are not working near the library.',
      area: 'Library area',
      reportStatus: 'Pending',
      submittedAt: '20 Nov 2026',
      publication: _PublicationState.awaitingReview,
    ),
    const _SampleFeedItem(
      id: 'SAMPLE-102',
      category: 'Facilities',
      description: 'A damaged chair has been reported in a shared study space.',
      area: 'Academic block',
      reportStatus: 'In Progress',
      submittedAt: '19 Nov 2026',
      publication: _PublicationState.awaitingReview,
    ),
    const _SampleFeedItem(
      id: 'SAMPLE-103',
      category: 'Maintenance',
      description: 'Water is leaking in a public washroom.',
      area: 'Main building',
      reportStatus: 'In Progress',
      submittedAt: '18 Nov 2026',
      publication: _PublicationState.published,
    ),
    const _SampleFeedItem(
      id: 'SAMPLE-104',
      category: 'Safety',
      description: 'A report contains details that require a privacy review.',
      area: 'Location withheld',
      reportStatus: 'Pending',
      submittedAt: '17 Nov 2026',
      publication: _PublicationState.hidden,
      requiresCarefulReview: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _search.addListener(_refreshSearch);
    if (_live) _loadLive();
  }

  Future<void> _loadLive() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final reports = await widget.repository!.fetchAllFeedReports();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(reports.map(_SampleFeedItem.fromReport));
        _loading = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loading = false;
      });
    }
  }

  void _refreshSearch() => setState(() {});

  @override
  void dispose() {
    _search.removeListener(_refreshSearch);
    _search.dispose();
    super.dispose();
  }

  int _count(_PublicationState state) =>
      _items.where((item) => item.publication == state).length;

  List<_SampleFeedItem> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _items.where((item) {
      if (_filter != null && item.publication != _filter) return false;
      if (q.isEmpty) return true;
      return [item.id, item.description, item.category, item.area]
          .any((value) => value.toLowerCase().contains(q));
    }).toList(growable: false);
  }

  Future<void> _review(_SampleFeedItem item) async {
    final decision = await showDialog<_PublicationState>(
      context: context,
      builder: (context) => _PublicationReviewDialog(item: item),
    );
    if (!mounted || decision == null || item.publication == decision) return;
    final index = _items.indexWhere((record) => record.id == item.id);
    if (index == -1) return;
    if (_live) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        final repo = widget.repository!;
        await switch (decision) {
          _PublicationState.published => repo.publish(item.dbId!),
          _PublicationState.hidden => repo.hideFromFeed(item.dbId!),
          _PublicationState.awaitingReview => repo.returnToReview(item.dbId!),
        };
        if (!mounted) return;
        setState(() => _items[index] = item.withPublication(decision));
        messenger.showSnackBar(
          SnackBar(content: Text('${item.id}: ${decision.label}. Saved.')),
        );
      } on RepositoryException catch (e) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    setState(() => _items[index] = item.withPublication(decision));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.id}: ${decision.label} (preview only). No database changes.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visible = _visible;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1130),
        child: ListView(
          key: const Key('feed-admin-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 52),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('feed-admin-back'),
                  onPressed: widget.onReturnToReports,
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back to incident reports',
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text('Campus Feed', style: theme.textTheme.headlineMedium),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 48, top: 2),
              child: Text(
                'Review which incident reports should appear in the student feed.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 22),
            _ReviewSummary(
              awaiting: _count(_PublicationState.awaitingReview),
              published: _count(_PublicationState.published),
              hidden: _count(_PublicationState.hidden),
            ),
            const SizedBox(height: 26),
            Text('Publication review', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Select a report to review its public-facing content.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('feed-admin-search'),
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Search reports, areas or categories',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterOption(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 7),
                  for (final state in _PublicationState.values) ...[
                    _FilterOption(
                      label: state.label,
                      selected: _filter == state,
                      onTap: () => setState(() => _filter = state),
                    ),
                    const SizedBox(width: 7),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_live && _loading)
              const Padding(
                padding: EdgeInsets.all(38),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_live && _loadError != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Text(_loadError!),
                      TextButton(onPressed: _loadLive, child: const Text('Retry')),
                    ],
                  ),
                ),
              )
            else if (visible.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(38),
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined, color: scheme.onSurfaceVariant, size: 34),
                      const SizedBox(height: 12),
                      const Text('No matching reports'),
                    ],
                  ),
                ),
              )
            else
              for (final item in visible) ...[
                _FeedReviewCard(
                  item: item,
                  onReview: () => _review(item),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}


class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({
    required this.awaiting,
    required this.published,
    required this.hidden,
  });
  final int awaiting;
  final int published;
  final int hidden;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _SummaryChip(label: 'Awaiting review', count: awaiting, tone: scheme.primary),
        _SummaryChip(label: 'Published', count: published, tone: const Color(0xFF14806A)),
        _SummaryChip(label: 'Hidden', count: hidden, tone: scheme.onSurfaceVariant),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.count, required this.tone});
  final String label;
  final int count;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$count', style: TextStyle(color: tone, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(width: 9),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

class _FilterOption extends StatelessWidget {
  const _FilterOption({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class _FeedReviewCard extends StatelessWidget {
  const _FeedReviewCard({required this.item, required this.onReview});
  final _SampleFeedItem item;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final narrow = MediaQuery.sizeOf(context).width < 620;
    final header = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(item.category, style: theme.textTheme.titleMedium),
        _StatePill(state: item.publication),
      ],
    );
    final review = OutlinedButton.icon(
      key: Key('feed-admin-review-${item.id}'),
      onPressed: onReview,
      icon: const Icon(Icons.visibility_outlined, size: 17),
      label: const Text('Review'),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (narrow) ...[
              header,
              const SizedBox(height: 12),
              Text(item.description, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 10),
              Text('${item.area} · ${item.submittedAt}', style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              Text('Incident status: ${item.reportStatus}', style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              Align(alignment: Alignment.centerRight, child: review),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.assignment_outlined, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        header,
                        const SizedBox(height: 9),
                        Text(item.description, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 9),
                        Text('${item.area} · ${item.submittedAt} · Incident: ${item.reportStatus}',
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  review,
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.state});
  final _PublicationState state;

  @override
  Widget build(BuildContext context) {
    final Color tone = switch (state) {
      _PublicationState.awaitingReview => const Color(0xFFC48825),
      _PublicationState.published => const Color(0xFF12826B),
      _PublicationState.hidden => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        state.label,
        style: TextStyle(color: tone, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}

class _PublicationReviewDialog extends StatefulWidget {
  const _PublicationReviewDialog({required this.item});
  final _SampleFeedItem item;

  @override
  State<_PublicationReviewDialog> createState() => _PublicationReviewDialogState();
}

class _PublicationReviewDialogState extends State<_PublicationReviewDialog> {
  bool _privacyConfirmed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      scrollable: true,
      title: Text('Review ${item.id}'),
      content: SizedBox(
        width: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatePill(state: item.publication),
                Chip(label: Text('Incident: ${item.reportStatus}')),
              ],
            ),
            const SizedBox(height: 16),
            Text('Public-facing preview', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(item.category, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(item.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(item.area, style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: scheme.primaryContainer.withValues(alpha: .45),
              ),
              child: const Text(
                'Privacy check: do not expose the reporter, account details, precise private location or restricted media. Publication does not change the incident status.',
              ),
            ),
            if (item.requiresCarefulReview) ...[
              const SizedBox(height: 10),
              Text('Additional privacy review required.',
                style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 8),
            CheckboxListTile(
              key: const Key('feed-admin-privacy-check'),
              value: _privacyConfirmed,
              onChanged: (value) => setState(() => _privacyConfirmed = value ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I have reviewed the public-facing content.'),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const Key('feed-admin-hide'),
          onPressed: () => Navigator.of(context).pop(_PublicationState.hidden),
          child: const Text('Hide'),
        ),
        if (item.publication != _PublicationState.awaitingReview)
          TextButton(
            key: const Key('feed-admin-return-review'),
            onPressed: () => Navigator.of(context).pop(_PublicationState.awaitingReview),
            child: const Text('Return to review'),
          ),
        FilledButton(
          key: const Key('feed-admin-publish'),
          onPressed: !_privacyConfirmed || item.requiresCarefulReview
              ? null
              : () => Navigator.of(context).pop(_PublicationState.published),
          child: const Text('Publish'),
        ),
      ],
    );
  }
}

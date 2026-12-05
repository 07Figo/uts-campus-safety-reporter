import 'package:flutter/material.dart';

import '../../data/models/report_category.dart';
import '../../data/models/report_comment.dart';
import '../../data/repositories/admin_moderation_repository.dart';
import '../../data/repositories/repository_exception.dart';

String _commentStamp(DateTime value) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = value.toLocal();
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} ${d.year} · $h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// Presentation-only staff moderation workflow. All records are fictional and
/// changes stay in memory. This page never calls Supabase or any repository.
/// Member 4 must approve publication, identity, audit and RLS contracts before
/// real comments or staff actions can be integrated.
class CommentsModerationPreviewPage extends StatefulWidget {
  const CommentsModerationPreviewPage({
    super.key,
    this.onReturnToReports,
    this.repository,
  });

  final VoidCallback? onReturnToReports;

  /// Live mode: real comments, moderation and staff replies (Supabase,
  /// audit-logged). Null keeps the fictional preview records.
  final AdminModerationRepository? repository;

  @override
  State<CommentsModerationPreviewPage> createState() =>
      _CommentsModerationPreviewPageState();
}

enum _ModerationStatus { needsReview, visible, hidden }

extension _ModerationStatusText on _ModerationStatus {
  String get label => switch (this) {
    _ModerationStatus.needsReview => 'Needs review',
    _ModerationStatus.visible => 'Visible',
    _ModerationStatus.hidden => 'Hidden',
  };
}

class _ModerationComment {
  const _ModerationComment({
    required this.id,
    required this.reportId,
    required this.category,
    required this.author,
    required this.message,
    required this.time,
    required this.status,
    this.helpful = 0,
    this.isStaff = false,
    this.replyTo,
    this.parentCommentId,
    this.dbReportId,
  });

  /// Live only: database id of the report (needed for staff replies).
  final String? dbReportId;

  final String id;
  final String reportId;
  final String category;
  final String author;
  final String message;
  final String time;
  final _ModerationStatus status;
  final int helpful;
  final bool isStaff;
  final String? replyTo;
  // Stable parent ID used to render staff replies within the original thread.
  final String? parentCommentId;

  _ModerationComment withStatus(_ModerationStatus next) =>
      _ModerationComment(
        id: id,
        reportId: reportId,
        category: category,
        author: author,
        message: message,
        time: time,
        status: next,
        helpful: helpful,
        isStaff: isStaff,
        replyTo: replyTo,
        parentCommentId: parentCommentId,
        dbReportId: dbReportId,
      );
}

/// Live comments -> moderation rows. Replies show the parent's author.
List<_ModerationComment> _fromLive(List<ModerationComment> rows) {
  String authorOf(ModerationComment c) =>
      c.isStaff ? 'Campus Safety Team' : (c.authorEmail ?? 'Student');
  final authors = {for (final c in rows) c.id: authorOf(c)};
  // Oldest first so replies follow their parent comment.
  final sorted = [...rows]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return [
    for (final c in sorted)
      _ModerationComment(
        id: c.id,
        reportId: c.reportCode,
        dbReportId: c.reportId,
        category: ReportCategory.fromDb(c.category).label,
        author: authorOf(c),
        message: c.body,
        time: _commentStamp(c.createdAt),
        status: switch (c.status) {
          CommentStatus.needsReview => _ModerationStatus.needsReview,
          CommentStatus.visible => _ModerationStatus.visible,
          CommentStatus.hidden => _ModerationStatus.hidden,
        },
        helpful: c.helpfulCount,
        isStaff: c.isStaff,
        replyTo: c.parentId == null ? null : (authors[c.parentId] ?? c.replyTo),
        parentCommentId: c.parentId,
      ),
  ];
}

class _CommentsModerationPreviewPageState
    extends State<CommentsModerationPreviewPage> {
  final _search = TextEditingController();
  _ModerationStatus? _filter;
  int _replySequence = 200;

  // These comments refer to SAMPLE-103, the published example in Campus Feed.
  // They are deliberately local: neither this page nor the Student Feed writes
  // to shared Supabase tables.
  bool get _live => widget.repository != null;
  bool _loading = false;
  String? _loadError;

  late final List<_ModerationComment> _comments = _live ? <_ModerationComment>[] : [
    const _ModerationComment(
      id: 'COMMENT-101',
      reportId: 'SAMPLE-103',
      category: 'Maintenance',
      author: 'Rina K.',
      message: 'The leak is still visible near the washroom entrance.',
      time: '20 Nov 2026 · 9:30 AM',
      status: _ModerationStatus.needsReview,
      helpful: 2,
    ),
    const _ModerationComment(
      id: 'COMMENT-102',
      reportId: 'SAMPLE-103',
      category: 'Maintenance',
      author: 'Alex T.',
      message: 'I noticed water on the floor this morning as well.',
      time: '20 Nov 2026 · 8:15 AM',
      status: _ModerationStatus.visible,
      helpful: 4,
    ),
    const _ModerationComment(
      id: 'COMMENT-103',
      reportId: 'SAMPLE-103',
      category: 'Maintenance',
      author: 'Campus Safety Team',
      message: 'Thank you for the update. Maintenance has been informed.',
      time: '20 Nov 2026 · 8:40 AM',
      status: _ModerationStatus.visible,
      isStaff: true,
      replyTo: 'Alex T.',
      parentCommentId: 'COMMENT-102',
    ),
    const _ModerationComment(
      id: 'COMMENT-104',
      reportId: 'SAMPLE-103',
      category: 'Maintenance',
      author: 'Sample account',
      message: 'This comment was hidden during a moderation review.',
      time: '19 Nov 2026 · 4:10 PM',
      status: _ModerationStatus.hidden,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    if (_live) _loadLive();
  }

  Future<void> _loadLive() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final rows = await widget.repository!.fetchComments(limit: 200);
      if (!mounted) return;
      setState(() {
        _comments
          ..clear()
          ..addAll(_fromLive(rows));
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

  void _showSaved(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _onSearchChanged() => setState(() {});

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  // Count student comments requiring moderation; staff replies are attached
  // to the parent comment and are not a second moderation queue entry.
  int _count(_ModerationStatus status) => _comments
      .where((comment) => !comment.isStaff && comment.status == status)
      .length;

  List<_ModerationComment> _repliesFor(String parentId) => _comments
      .where((comment) => comment.parentCommentId == parentId)
      .toList(growable: false);

  List<_ModerationComment> get _visibleComments {
    final query = _search.text.trim().toLowerCase();
    return _comments.where((comment) {
      if (comment.parentCommentId != null) return false;
      if (_filter != null && comment.status != _filter) return false;
      if (query.isEmpty) return true;
      final textToSearch = <String>[
        comment.reportId,
        comment.category,
        comment.author,
        comment.message,
        for (final reply in _repliesFor(comment.id)) ...[
          reply.author,
          reply.message,
        ],
      ];
      return textToSearch.any((text) => text.toLowerCase().contains(query));
    }).toList(growable: false);
  }

  void _showLocalNotice() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Preview updated locally. No database changes were made.'),
      ),
    );
  }

  Future<void> _changeStatus(
    _ModerationComment comment,
    _ModerationStatus next,
  ) async {
    final action = next == _ModerationStatus.hidden
        ? 'Hide comment'
        : next == _ModerationStatus.visible &&
                comment.status == _ModerationStatus.hidden
            ? 'Restore comment'
            : 'Approve comment';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(action),
        content: Text(
          next == _ModerationStatus.hidden
              ? 'Hide this comment from the discussion?'
              : next == _ModerationStatus.visible &&
                      comment.status == _ModerationStatus.hidden
                  ? 'Make this comment visible again?'
                  : 'Approve this comment for the discussion?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('moderation-confirm-status'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final index = _comments.indexWhere((entry) => entry.id == comment.id);
    if (index < 0) return;
    if (_live) {
      try {
        await widget.repository!.setCommentStatus(
          comment.id,
          switch (next) {
            _ModerationStatus.needsReview => CommentStatus.needsReview,
            _ModerationStatus.visible => CommentStatus.visible,
            _ModerationStatus.hidden => CommentStatus.hidden,
          },
        );
        if (!mounted) return;
        setState(() => _comments[index] = _comments[index].withStatus(next));
        _showSaved('$action: saved.');
      } on RepositoryException catch (e) {
        _showSaved(e.message);
      }
      return;
    }
    setState(() => _comments[index] = _comments[index].withStatus(next));
    _showLocalNotice();
  }

  Future<void> _reply(_ModerationComment comment) async {
    if (comment.status != _ModerationStatus.visible) return;
    // Let the TextField own its internal controller for the duration of the
    // dialog. Manually disposing a controller as soon as showDialog completes
    // can race the closing transition while the TextField is still mounted.
    String replyDraft = '';
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Reply as Campus Safety Team'),
          content: SizedBox(
            width: 470,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  key: const Key('moderation-reply-quote'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(dialogContext).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Replying to ${comment.author}',
                          style: Theme.of(dialogContext).textTheme.labelMedium),
                      const SizedBox(height: 7),
                      Text(
                        comment.message,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(dialogContext).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('moderation-reply-input'),
                  onChanged: (value) =>
                      setDialogState(() => replyDraft = value),
                  autofocus: true,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Staff reply',
                    hintText: 'Write a helpful update for students',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('moderation-send-reply'),
              onPressed: replyDraft.trim().isEmpty
                  ? null
                  : () => Navigator.of(dialogContext).pop(replyDraft.trim()),
              child: const Text('Add reply'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || text == null || text.isEmpty) return;
    // Recheck the actual record, not a possibly stale tap-time status.
    final index = _comments.indexWhere((entry) => entry.id == comment.id);
    if (index < 0 || _comments[index].status != _ModerationStatus.visible) return;
    if (_live) {
      try {
        await widget.repository!.replyAsStaff(
          reportId: comment.dbReportId!,
          parentCommentId: comment.id,
          text: text,
        );
        if (!mounted) return;
        _search.clear();
        setState(() => _filter = null);
        await _loadLive();
        _showSaved('Reply posted as Campus Safety Team.');
      } on RepositoryException catch (e) {
        _showSaved(e.message);
      }
      return;
    }
    _search.clear();
    setState(() {
      _filter = null;
      _replySequence++;
      _comments.insert(
        index + 1,
        _ModerationComment(
          id: 'STAFF-$_replySequence',
          reportId: comment.reportId,
          category: comment.category,
          author: 'Campus Safety Team',
          message: text,
          time: 'Just now',
          status: _ModerationStatus.visible,
          isStaff: true,
          replyTo: comment.author,
          parentCommentId: comment.id,
        ),
      );
    });
    _showLocalNotice();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final visible = _visibleComments;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1150),
        child: ListView(
          key: const Key('moderation-scroll'),
          padding: EdgeInsets.fromLTRB(narrow ? 18 : 30, 28, narrow ? 18 : 30, 52),
          children: [
            Row(
              children: [
                if (narrow && widget.onReturnToReports != null) ...[
                  IconButton(
                    tooltip: 'Back to incident reports',
                    onPressed: widget.onReturnToReports,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text('Moderation', style: theme.textTheme.headlineMedium),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              'Review comments and respond to students in the Campus Feed.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 26),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _MetricChip(
                  key: const Key('moderation-metric-needsReview'),
                  label: 'Needs review',
                  count: _count(_ModerationStatus.needsReview),
                ),
                _MetricChip(
                  key: const Key('moderation-metric-visible'),
                  label: 'Visible',
                  count: _count(_ModerationStatus.visible),
                ),
                _MetricChip(
                  key: const Key('moderation-metric-hidden'),
                  label: 'Hidden',
                  count: _count(_ModerationStatus.hidden),
                ),
              ],
            ),
            const SizedBox(height: 31),
            Text('Comments', style: theme.textTheme.titleLarge),
            const SizedBox(height: 5),
            Text(
              'Search by comment, author or report.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              key: const Key('moderation-search'),
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Search comments, students or report IDs',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == null,
                    onTap: () => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 8),
                  for (final status in _ModerationStatus.values) ...[
                    _FilterChip(
                      key: Key('moderation-filter-${status.name}'),
                      label: status.label,
                      selected: _filter == status,
                      onTap: () => setState(() => _filter = status),
                    ),
                    const SizedBox(width: 8),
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
                      Icon(Icons.mark_chat_read_outlined,
                          size: 36, color: scheme.onSurfaceVariant),
                      const SizedBox(height: 12),
                      const Text('No comments match your filters'),
                    ],
                  ),
                ),
              )
            else
              for (final comment in visible) ...[
                _CommentCard(
                  key: Key('moderation-comment-${comment.id}'),
                  comment: comment,
                  replies: _repliesFor(comment.id),
                  onApprove: comment.status == _ModerationStatus.needsReview
                      ? () => _changeStatus(comment, _ModerationStatus.visible)
                      : null,
                  onHide: comment.status != _ModerationStatus.hidden
                      ? () => _changeStatus(comment, _ModerationStatus.hidden)
                      : null,
                  onRestore: comment.status == _ModerationStatus.hidden
                      ? () => _changeStatus(comment, _ModerationStatus.visible)
                      : null,
                  onReply: comment.status == _ModerationStatus.visible
                      ? () => _reply(comment)
                      : null,
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    super.key,
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Read-only summary: retain the card, but use compact spacing.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.zero,
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    super.key,
    required this.comment,
    required this.replies,
    this.onApprove,
    this.onHide,
    this.onRestore,
    this.onReply,
  });

  final _ModerationComment comment;
  final List<_ModerationComment> replies;
  final VoidCallback? onApprove;
  final VoidCallback? onHide;
  final VoidCallback? onRestore;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final staff = comment.isStaff;
    final statusColor = switch (comment.status) {
      _ModerationStatus.needsReview => const Color(0xFFB36B00),
      _ModerationStatus.visible => const Color(0xFF187B53),
      _ModerationStatus.hidden => scheme.onSurfaceVariant,
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(narrow ? 17 : 23),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(comment.category,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
                Text(comment.reportId,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    )),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    color: statusColor.withValues(alpha: .10),
                  ),
                  child: Text(comment.status.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor, fontWeight: FontWeight.w700,
                      )),
                ),
              ],
            ),
            const SizedBox(height: 19),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(staff ? Icons.shield_outlined : Icons.person_outline,
                      size: 21, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(comment.author,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              )),
                          if (staff)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: scheme.primaryContainer,
                              ),
                              child: Text('Staff', style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onPrimaryContainer,
                              )),
                            ),
                          Text(comment.time,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              )),
                        ],
                      ),
                      if (comment.replyTo != null) ...[
                        const SizedBox(height: 5),
                        Text('Reply to ${comment.replyTo}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            )),
                      ],
                      const SizedBox(height: 11),
                      Text(comment.message, style: theme.textTheme.bodyLarge?.copyWith(
                        height: 1.45,
                      )),
                      if (comment.status == _ModerationStatus.visible && comment.helpful > 0) ...[
                        const SizedBox(height: 9),
                        Text('Helpful · ${comment.helpful}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            )),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (replies.isNotEmpty) ...[
              const SizedBox(height: 16),
              for (final reply in replies)
                Padding(
                  padding: EdgeInsets.only(
                    left: narrow ? 0 : 53,
                    bottom: 8,
                  ),
                  child: Container(
                    key: Key('moderation-thread-reply-${reply.id}'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              reply.author,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (reply.isStaff)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Staff',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            Text(
                              reply.time,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          reply.message,
                          style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onReply != null)
                  OutlinedButton.icon(
                    key: Key('moderation-reply-${comment.id}'),
                    onPressed: onReply,
                    icon: const Icon(Icons.reply_rounded, size: 18),
                    label: const Text('Reply'),
                  ),
                if (onHide != null)
                  TextButton(
                    key: Key('moderation-hide-${comment.id}'),
                    onPressed: onHide,
                    child: const Text('Hide'),
                  ),
                if (onRestore != null)
                  TextButton(
                    key: Key('moderation-restore-${comment.id}'),
                    onPressed: onRestore,
                    child: const Text('Restore'),
                  ),
                if (onApprove != null)
                  FilledButton(
                    key: Key('moderation-approve-${comment.id}'),
                    onPressed: onApprove,
                    child: const Text('Approve'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

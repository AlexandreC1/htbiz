import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';
import '../../models/moderation_models.dart';
import '../../services/app_exception.dart';
import '../../services/business_service.dart';
import '../../services/localization_service.dart';
import '../../services/moderation_service.dart';
import '../../widgets/app_toast.dart';

String _formatDate(DateTime date) {
  final local = date.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}

class AdminDeskScreen extends StatelessWidget {
  const AdminDeskScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(localization.t('moderation_desk')),
          bottom: TabBar(
            tabs: [
              Tab(text: localization.t('moderation_reports')),
              Tab(text: localization.t('moderation_verifications')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ReportsTab(), _VerificationsTab()],
        ),
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.confirmLabel,
    this.message,
    this.hint,
    this.showNote = true,
    this.requireNote = false,
    this.destructive = false,
  });

  final String title;
  final String confirmLabel;
  final String? message;
  final String? hint;
  final bool showNote;
  final bool requireNote;
  final bool destructive;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    final canConfirm =
        !widget.requireNote || _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.message != null) Text(widget.message!),
            if (widget.showNote) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                maxLength: 500,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText:
                      widget.hint ?? localization.t('moderation_note_hint'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(localization.t('cancel')),
        ),
        ElevatedButton(
          onPressed: canConfirm
              ? () => Navigator.pop(context, _controller.text.trim())
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor:
                widget.destructive ? Colors.red : AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ReportsTab extends StatefulWidget {
  const _ReportsTab();

  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  final _service = ModerationService();
  List<AdminReport> _reports = const [];
  bool _loading = true;
  bool _failed = false;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final reports = await _service.getOpenReports();
      if (!mounted) return;
      setState(() => _reports = reports);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resolve(AdminReport report, String action) async {
    final localization =
        Provider.of<LocalizationService>(context, listen: false);
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(
        title: localization.t('moderation_action_$action'),
        message: localization.t('moderation_confirm_message'),
        confirmLabel: localization.t('confirm'),
        destructive: action != 'dismiss',
      ),
    );
    if (note == null || !mounted) return;

    setState(() => _busyId = report.id);
    try {
      await _service.resolveReport(report.id, action, note: note);
      if (!mounted) return;
      AppToast.success(context, localization.t('moderation_done'));
      await _load();
    } catch (e) {
      if (mounted) AppToast.error(context, AppException.from(e).message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_failed) ...[
            Text(localization.t('moderation_load_failed')),
            TextButton.icon(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(localization.t('retry')),
            ),
          ],
          if (!_loading && !_failed && _reports.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                localization.t('moderation_no_reports'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          for (final report in _reports)
            _ReportCard(
              report: report,
              busy: _busyId == report.id,
              onAction:
                  _busyId == null ? (action) => _resolve(report, action) : null,
            ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.busy,
    required this.onAction,
  });

  final AdminReport report;
  final bool busy;
  final ValueChanged<String>? onAction;

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    final rating = report.reviewRating;
    final comment = report.reviewComment;
    final imageUrl = report.imageUrl;
    final note = report.note;
    final author = report.targetAuthorName ?? report.targetAuthorId;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(
                    localization.t('moderation_target_${report.targetType}'),
                  ),
                ),
                Chip(
                  label: Text(localization.t('report_reason_${report.reason}')),
                  backgroundColor: Colors.red[50],
                ),
                Text(
                  _formatDate(report.createdAt),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
            if (report.businessName != null) ...[
              const SizedBox(height: 8),
              Text(
                report.businessName!,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            if (rating != null) ...[
              const SizedBox(height: 4),
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    index < rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 16,
                  ),
                ),
              ),
            ],
            if (comment != null && comment.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(comment),
            ],
            if (imageUrl != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    width: 140,
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (author != null)
              Text('${localization.t('moderation_author')}: $author'),
            Text(
              '${localization.t('moderation_reporters')}: '
              '${report.reporterCount}',
            ),
            Text(
              '${localization.t('moderation_author_history')}: '
              '${report.authorActionedCount}',
            ),
            if (report.targetHidden)
              Text(
                localization.t('moderation_currently_hidden'),
                style: TextStyle(
                  color: Colors.orange[800],
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (note != null && note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${localization.t('moderation_reporter_note')}: $note',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 12),
            if (busy)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final action in report.availableActions)
                    OutlinedButton(
                      onPressed: onAction == null
                          ? null
                          : () => onAction?.call(action),
                      style: action == 'dismiss'
                          ? null
                          : OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                      child: Text(localization.t('moderation_action_$action')),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _VerificationsTab extends StatefulWidget {
  const _VerificationsTab();

  @override
  State<_VerificationsTab> createState() => _VerificationsTabState();
}

class _VerificationsTabState extends State<_VerificationsTab> {
  final _service = ModerationService();
  final _businessService = BusinessService();
  List<PendingVerification> _items = const [];
  bool _loading = true;
  bool _failed = false;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await _service.getPendingVerifications();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openDocument(PendingVerification item) async {
    final localization =
        Provider.of<LocalizationService>(context, listen: false);
    final path = item.patentDocUrl;
    if (path == null || path.isEmpty) {
      AppToast.warning(context, localization.t('verification_no_document'));
      return;
    }
    try {
      final url = path.startsWith('http')
          ? path
          : await _businessService.getPatentSignedUrl(path);
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!opened) {
        AppToast.error(context, localization.t('link_open_failed'));
      }
    } catch (e) {
      if (mounted) AppToast.error(context, AppException.from(e).message);
    }
  }

  Future<void> _review(
    PendingVerification item, {
    required bool approve,
  }) async {
    final localization =
        Provider.of<LocalizationService>(context, listen: false);
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(
        title: localization.t(
          approve ? 'verification_approve_title' : 'verification_reject_title',
        ),
        message: item.name,
        confirmLabel: localization.t(
          approve ? 'verification_approve' : 'verification_reject',
        ),
        hint: approve ? null : localization.t('verification_reject_hint'),
        showNote: !approve,
        requireNote: !approve,
        destructive: !approve,
      ),
    );
    if (note == null || !mounted) return;

    setState(() => _busyId = item.businessId);
    try {
      await _service.reviewVerification(
        item.businessId,
        approve: approve,
        note: note,
      );
      if (!mounted) return;
      AppToast.success(context, localization.t('verification_updated'));
      await _load();
    } catch (e) {
      if (mounted) AppToast.error(context, AppException.from(e).message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _buildItem(
    PendingVerification item,
    LocalizationService localization,
  ) {
    final idle = _busyId == null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '${item.category} · ${item.address}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              '${localization.t('verification_submitted_on')}: '
              '${_formatDate(item.submittedAt)}',
            ),
            SelectableText(
              '${localization.t('verification_owner')}: ${item.ownerId}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (_busyId == item.businessId)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openDocument(item),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(localization.t('verification_open_document')),
                  ),
                  ElevatedButton(
                    onPressed: idle ? () => _review(item, approve: true) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      foregroundColor: Colors.white,
                    ),
                    child: Text(localization.t('verification_approve')),
                  ),
                  OutlinedButton(
                    onPressed:
                        idle ? () => _review(item, approve: false) : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: Text(localization.t('verification_reject')),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_failed) ...[
            Text(localization.t('moderation_load_failed')),
            TextButton.icon(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(localization.t('retry')),
            ),
          ],
          if (!_loading && !_failed && _items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                localization.t('moderation_no_verifications'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          for (final item in _items) _buildItem(item, localization),
        ],
      ),
    );
  }
}

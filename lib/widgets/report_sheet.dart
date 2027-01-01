import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/moderation_models.dart';
import '../services/app_exception.dart';
import '../services/localization_service.dart';
import '../services/moderation_service.dart';
import 'app_toast.dart';

Future<void> showReportSheet(
  BuildContext context, {
  required String targetType,
  required String targetId,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReportSheet(targetType: targetType, targetId: targetId),
  );
  if (sent != true || !context.mounted) return;
  final localization = Provider.of<LocalizationService>(context, listen: false);
  AppToast.success(context, localization.t('report_sent'));
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.targetType, required this.targetId});

  final String targetType;
  final String targetId;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _service = ModerationService();
  final _noteController = TextEditingController();
  String? _reason;
  bool _sending = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _service.submitReport(
        targetType: widget.targetType,
        targetId: widget.targetId,
        reason: reason,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      AppToast.error(context, AppException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                localization.t('report_title'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                localization.t('report_choose_reason'),
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              for (final reason in reportReasons)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _reason == reason
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: _reason == reason ? AppColors.primary : null,
                  ),
                  title: Text(localization.t('report_reason_$reason')),
                  onTap:
                      _sending ? null : () => setState(() => _reason = reason),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                enabled: !_sending,
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: localization.t('report_note_hint'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _reason == null || _sending ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(localization.t('report_submit')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

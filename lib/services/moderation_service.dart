import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/moderation_models.dart';
import 'app_exception.dart';
import 'cache_service.dart';

class ModerationService {
  ModerationService({SupabaseClient? client}) : _client = client;
  final SupabaseClient? _client;
  SupabaseClient get supabase => _client ?? Supabase.instance.client;

  String get _requireUserId {
    final id = supabase.auth.currentUser?.id;
    if (id == null) {
      throw const AppException(
        AppErrorKind.unauthenticated,
        'Please sign in to continue.',
      );
    }
    return id;
  }

  static String? _cleanNote(String? note) {
    final trimmed = note?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<List<Map<String, dynamic>>> _rpcRows(
    String functionName, {
    Map<String, dynamic>? params,
    required String whileDoing,
  }) async {
    final rows = await Net.call<List<dynamic>>(
      () async =>
          (await supabase.rpc(functionName, params: params)) as List<dynamic>,
      attempts: Net.defaultAttempts,
      whileDoing: whileDoing,
    );
    return rows.map((row) => (row as Map).cast<String, dynamic>()).toList();
  }

  Future<void> submitReport({
    required String targetType,
    required String targetId,
    required String reason,
    String? note,
  }) async {
    _requireUserId;
    await Net.call(
      () => supabase.rpc('submit_report', params: {
        'p_target_type': targetType,
        'p_target_id': targetId,
        'p_reason': reason,
        'p_note': _cleanNote(note),
      }),
      attempts: 2,
      whileDoing: 'send your report',
    );
  }

  Future<void> blockUser(String userId, {String? businessId}) async {
    _requireUserId;
    await Net.call(
      () => supabase.rpc('block_user', params: {'p_user_id': userId}),
      attempts: 2,
      whileDoing: 'block that user',
    );
    if (businessId != null) {
      await CacheService.instance.remove('reviews_$businessId');
    }
  }

  Future<void> unblockUser(String userId) async {
    _requireUserId;
    await Net.call(
      () => supabase.rpc('unblock_user', params: {'p_user_id': userId}),
      attempts: 2,
      whileDoing: 'unblock that user',
    );
  }

  Future<List<BlockedUser>> getBlockedUsers() async {
    final userId = _requireUserId;
    final rows = await Net.call(
      () => supabase
          .from('user_blocks')
          .select('blocked_id, blocked_name, created_at')
          .eq('blocker_id', userId)
          .order('created_at', ascending: false),
      attempts: Net.defaultAttempts,
      whileDoing: 'load blocked users',
    );
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(BlockedUser.fromJson)
        .toList();
  }

  Future<List<AdminReport>> getOpenReports({int limit = 50}) async {
    final rows = await _rpcRows(
      'admin_list_reports',
      params: {'p_status': 'open', 'p_limit': limit, 'p_before': null},
      whileDoing: 'load reports',
    );
    return rows.map(AdminReport.fromJson).toList();
  }

  Future<void> resolveReport(
    String reportId,
    String action, {
    String? note,
  }) async {
    await Net.call(
      () => supabase.rpc('admin_resolve_report', params: {
        'p_report_id': reportId,
        'p_action': action,
        'p_note': _cleanNote(note),
      }),
      whileDoing: 'resolve that report',
    );
  }

  Future<List<PendingVerification>> getPendingVerifications() async {
    final rows = await _rpcRows(
      'admin_list_pending_verifications',
      whileDoing: 'load pending verifications',
    );
    return rows.map(PendingVerification.fromJson).toList();
  }

  Future<void> reviewVerification(
    String businessId, {
    required bool approve,
    String? note,
  }) async {
    final cleaned = _cleanNote(note);
    await Net.call(
      () => supabase.functions.invoke(
        'verify-business',
        body: {
          'business_id': businessId,
          'action': approve ? 'approve' : 'reject',
          if (cleaned != null) 'note': cleaned,
        },
      ),
      whileDoing: 'update that verification',
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../main.dart';
import '../../models/moderation_models.dart';
import '../../services/app_exception.dart';
import '../../services/localization_service.dart';
import '../../services/moderation_service.dart';
import '../../widgets/app_toast.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final _service = ModerationService();
  final List<BlockedUser> _users = [];
  final Set<String> _busyIds = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users = await _service.getBlockedUsers();
      if (!mounted) return;
      setState(() {
        _users
          ..clear()
          ..addAll(users);
      });
    } catch (e) {
      if (mounted) setState(() => _error = AppException.from(e).message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unblock(BlockedUser user) async {
    final localization =
        Provider.of<LocalizationService>(context, listen: false);
    setState(() => _busyIds.add(user.userId));
    try {
      await _service.unblockUser(user.userId);
      if (!mounted) return;
      setState(() => _users.removeWhere((u) => u.userId == user.userId));
      AppToast.success(context, localization.t('user_unblocked'));
    } catch (e) {
      if (mounted) AppToast.error(context, AppException.from(e).message);
    } finally {
      if (mounted) setState(() => _busyIds.remove(user.userId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final localization = Provider.of<LocalizationService>(context);
    return Scaffold(
      appBar: AppBar(title: Text(localization.t('blocked_users'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              ListTile(
                title: Text(_error!),
                trailing: TextButton(
                  onPressed: _loading ? null : _load,
                  child: Text(localization.t('retry')),
                ),
              ),
            if (!_loading && _error == null && _users.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  localization.t('blocked_users_empty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            for (final user in _users)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Text(
                    user.name.isEmpty
                        ? '?'
                        : user.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(user.name),
                trailing: _busyIds.contains(user.userId)
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        onPressed: () => _unblock(user),
                        child: Text(localization.t('unblock')),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

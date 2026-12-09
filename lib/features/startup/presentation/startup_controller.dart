import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/startup_state.dart';
import '../domain/storage_access.dart';

final startupControllerProvider =
    NotifierProvider<StartupController, StartupState>(StartupController.new);

class StartupController extends Notifier<StartupState> {
  Timer? _deadline;
  // Work settles after the check and cleanup, with the owner if cleanup failed.
  Future<StorageAccess?>? _work;

  @override
  StartupState build() {
    final lifecycle = ref;
    final access = lifecycle.watch(storageAccessProvider);
    lifecycle.onDispose(() => _deadline?.cancel());
    _start(lifecycle, access);
    return StartupState.checking;
  }

  void retry() {
    if (state == StartupState.checking ||
        state == StartupState.accessConfirmed) {
      return;
    }
    final lifecycle = ref;
    final access = lifecycle.read(storageAccessProvider);
    state = StartupState.checking;
    _start(lifecycle, access);
  }

  void _start(Ref lifecycle, StorageAccess access) {
    final deadline = Timer(const Duration(seconds: 10), () {
      state = StartupState.timedOut;
    });
    _deadline = deadline;
    _work = _checkAccess(lifecycle, access, deadline, _work);
  }

  Future<StorageAccess?> _checkAccess(
    Ref lifecycle,
    StorageAccess access,
    Timer deadline,
    Future<StorageAccess?>? previousWork,
  ) async {
    if (previousWork != null) {
      // The previous check and its cleanup both consume this attempt's time.
      final pendingRelease = await previousWork;
      if (!_isCurrent(lifecycle, deadline)) return pendingRelease;
      if (pendingRelease != null) {
        final unreleased = await _release(pendingRelease);
        if (!_isCurrent(lifecycle, deadline)) return unreleased;
        if (unreleased != null) {
          deadline.cancel();
          state = StartupState.readUnavailable;
          return unreleased;
        }
      }
    }

    StartupState outcome;
    try {
      final result = await Future<StorageAccessResult>.sync(access.check);
      outcome = switch (result) {
        StorageAccessResult.confirmed => StartupState.accessConfirmed,
        StorageAccessResult.readUnavailable => StartupState.readUnavailable,
        StorageAccessResult.writeUnavailable => StartupState.writeUnavailable,
      };
    } catch (_) {
      outcome = StartupState.readUnavailable;
    }

    if (_isCurrent(lifecycle, deadline)) {
      deadline.cancel();
      state = outcome;
      if (outcome == StartupState.accessConfirmed) return null;
    }
    return _release(access);
  }

  bool _isCurrent(Ref lifecycle, Timer deadline) =>
      lifecycle.mounted && identical(_deadline, deadline) && deadline.isActive;

  Future<StorageAccess?> _release(StorageAccess access) async {
    try {
      await access.release();
      return null;
    } catch (_) {
      return access;
    }
  }
}

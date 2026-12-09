import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/startup_state.dart';
import '../domain/storage_access.dart';

final startupControllerProvider =
    NotifierProvider<StartupController, StartupState>(StartupController.new);

class StartupController extends Notifier<StartupState> {
  @override
  StartupState build() {
    final lifecycle = ref;
    final access = lifecycle.watch(storageAccessProvider);
    final deadline = Timer(const Duration(seconds: 10), () {
      state = StartupState.timedOut;
    });
    lifecycle.onDispose(deadline.cancel);
    unawaited(_checkAccess(lifecycle, access, deadline));
    return StartupState.checking;
  }

  Future<void> _checkAccess(
    Ref lifecycle,
    StorageAccess access,
    Timer deadline,
  ) async {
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

    if (!lifecycle.mounted || !deadline.isActive) return;
    deadline.cancel();
    state = outcome;
  }
}

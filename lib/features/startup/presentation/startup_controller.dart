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
    final access = ref.watch(storageAccessProvider);
    unawaited(_checkAccess(ref, access));
    return StartupState.checking;
  }

  Future<void> _checkAccess(Ref lifecycle, StorageAccess access) async {
    final StorageAccessResult result;
    try {
      result = await Future<StorageAccessResult>.sync(access.check);
    } catch (_) {
      if (lifecycle.mounted) state = StartupState.readUnavailable;
      return;
    }

    if (!lifecycle.mounted) return;
    state = switch (result) {
      StorageAccessResult.confirmed => StartupState.accessConfirmed,
      StorageAccessResult.readUnavailable => StartupState.readUnavailable,
      StorageAccessResult.writeUnavailable => StartupState.writeUnavailable,
    };
  }
}

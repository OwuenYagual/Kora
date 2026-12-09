import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../appearance/domain/appearance_choice.dart';
import '../../appearance/domain/appearance_repository.dart';
import '../domain/startup_state.dart';
import '../domain/storage_access.dart';

final startupControllerProvider =
    NotifierProvider<StartupController, StartupState>(StartupController.new);

const _appearanceFallback = StartupReady(
  appearance: AppearanceChoice.system,
  appearanceWarning: true,
);

class StartupController extends Notifier<StartupState> {
  _StartupAttempt? _attempt;
  // Work settles after the check and cleanup, with the owner if cleanup failed.
  Future<StorageAccess?>? _work;

  @override
  StartupState build() {
    final lifecycle = ref;
    final access = lifecycle.watch(storageAccessProvider);
    lifecycle.onDispose(() => _attempt?.deadline.cancel());
    _start(lifecycle, access);
    return StartupBlocked.checking;
  }

  void retry() {
    if (state == StartupBlocked.checking || state is StartupReady) {
      return;
    }
    final lifecycle = ref;
    final access = lifecycle.read(storageAccessProvider);
    state = StartupBlocked.checking;
    _start(lifecycle, access);
  }

  void _start(Ref lifecycle, StorageAccess access) {
    final attempt = _StartupAttempt();
    attempt.deadline = Timer(const Duration(seconds: 10), () {
      if (attempt.readingAppearance) {
        // Keep the verified connection for the screens that will use it.
        attempt.accepted = true;
        state = _appearanceFallback;
      } else {
        state = StartupBlocked.timedOut;
      }
    });
    _attempt = attempt;
    _work = _runAttempt(lifecycle, access, attempt, _work);
  }

  Future<StorageAccess?> _runAttempt(
    Ref lifecycle,
    StorageAccess access,
    _StartupAttempt attempt,
    Future<StorageAccess?>? previousWork,
  ) async {
    if (previousWork != null) {
      // The previous check and its cleanup both consume this attempt's time.
      final pendingRelease = await previousWork;
      if (!_isCurrent(lifecycle, attempt)) return pendingRelease;
      if (pendingRelease != null) {
        final unreleased = await _release(pendingRelease);
        if (!_isCurrent(lifecycle, attempt)) return unreleased;
        if (unreleased != null) {
          attempt.deadline.cancel();
          state = StartupBlocked.readUnavailable;
          return unreleased;
        }
      }
    }

    final failure = await _accessFailure(access);
    if (!_isCurrent(lifecycle, attempt)) return _release(access);
    final outcome =
        failure ?? await _resolveAppearance(lifecycle, access, attempt);
    if (_isCurrent(lifecycle, attempt)) {
      attempt.deadline.cancel();
      attempt.accepted = outcome is StartupReady;
      state = outcome;
    }
    if (attempt.accepted) return null;
    return _release(access);
  }

  Future<StartupBlocked?> _accessFailure(StorageAccess access) async {
    try {
      final result = await Future<StorageAccessResult>.sync(access.check);
      return switch (result) {
        StorageAccessResult.confirmed => null,
        StorageAccessResult.readUnavailable => StartupBlocked.readUnavailable,
        StorageAccessResult.writeUnavailable => StartupBlocked.writeUnavailable,
      };
    } catch (_) {
      return StartupBlocked.readUnavailable;
    }
  }

  Future<StartupState> _resolveAppearance(
    Ref lifecycle,
    StorageAccess access,
    _StartupAttempt attempt,
  ) async {
    attempt.readingAppearance = true;
    try {
      final preference = await lifecycle
          .read(appearanceRepositoryProvider)
          .read();
      return switch (preference) {
        SavedAppearancePreference(:final choice) => StartupReady(
          appearance: choice,
        ),
        MissingAppearancePreference() => const StartupReady(
          appearance: AppearanceChoice.system,
        ),
        UnreadableAppearancePreference() => _appearanceFallback,
      };
    } catch (_) {
      // A failed preference query may be isolated or indicate lost access.
      attempt.readingAppearance = false;
      if (!_isCurrent(lifecycle, attempt)) return _appearanceFallback;
      return await _accessFailure(access) ?? _appearanceFallback;
    }
  }

  bool _isCurrent(Ref lifecycle, _StartupAttempt attempt) =>
      lifecycle.mounted &&
      identical(_attempt, attempt) &&
      attempt.deadline.isActive;

  Future<StorageAccess?> _release(StorageAccess access) async {
    try {
      await access.release();
      return null;
    } catch (_) {
      return access;
    }
  }
}

class _StartupAttempt {
  late final Timer deadline;
  bool readingAppearance = false;
  bool accepted = false;
}

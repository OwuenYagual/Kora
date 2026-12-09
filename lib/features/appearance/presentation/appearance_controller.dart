import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../startup/domain/startup_state.dart';
import '../../startup/presentation/startup_controller.dart';
import '../domain/appearance_choice.dart';

final appearanceControllerProvider =
    NotifierProvider<AppearanceController, AppearanceState>(
      AppearanceController.new,
    );

enum AppearanceSaveStatus { idle, saving, saved, failed }

class AppearanceState {
  const AppearanceState._({
    required this.effectiveChoice,
    this.pendingChoice,
    this.saveStatus = AppearanceSaveStatus.idle,
    this.appearanceWarning = false,
  });

  final AppearanceChoice effectiveChoice;
  final AppearanceChoice? pendingChoice;
  final AppearanceSaveStatus saveStatus;
  final bool appearanceWarning;
}

class AppearanceController extends Notifier<AppearanceState> {
  @override
  AppearanceState build() {
    final startup = ref.watch(startupControllerProvider);
    return AppearanceState._(
      effectiveChoice: startup.appearance,
      appearanceWarning: startup is StartupReady && startup.appearanceWarning,
    );
  }

  Future<void> select(AppearanceChoice choice) async {
    final lifecycle = ref;
    final previous = state;
    if (previous.saveStatus == AppearanceSaveStatus.saving ||
        lifecycle.read(startupControllerProvider) is! StartupReady) {
      return;
    }

    state = AppearanceState._(
      effectiveChoice: previous.effectiveChoice,
      pendingChoice: choice,
      saveStatus: AppearanceSaveStatus.saving,
      appearanceWarning: previous.appearanceWarning,
    );
    try {
      await lifecycle.read(appearanceRepositoryProvider).save(choice);
    } catch (_) {
      if (lifecycle.mounted) {
        state = AppearanceState._(
          effectiveChoice: previous.effectiveChoice,
          pendingChoice: choice,
          saveStatus: AppearanceSaveStatus.failed,
          appearanceWarning: previous.appearanceWarning,
        );
      }
      return;
    }
    if (lifecycle.mounted) {
      state = AppearanceState._(
        effectiveChoice: choice,
        saveStatus: AppearanceSaveStatus.saved,
      );
    }
  }

  Future<void> retry() async {
    final current = state;
    final choice = current.pendingChoice;
    if (current.saveStatus == AppearanceSaveStatus.failed && choice != null) {
      await select(choice);
    }
  }
}

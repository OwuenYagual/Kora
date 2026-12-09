import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../startup/domain/startup_state.dart';
import '../../startup/presentation/startup_controller.dart';
import '../domain/appearance_choice.dart';

final appearanceControllerProvider =
    NotifierProvider<AppearanceController, AppearanceState>(
      AppearanceController.new,
    );

class AppearanceState {
  const AppearanceState({required this.effectiveChoice, this.pendingChoice});

  final AppearanceChoice effectiveChoice;
  final AppearanceChoice? pendingChoice;
}

class AppearanceController extends Notifier<AppearanceState> {
  @override
  AppearanceState build() {
    final startup = ref.watch(startupControllerProvider);
    return AppearanceState(effectiveChoice: startup.appearance);
  }

  Future<void> select(AppearanceChoice choice) async {
    final lifecycle = ref;
    final previous = state;
    if (previous.pendingChoice != null ||
        lifecycle.read(startupControllerProvider) is! StartupReady) {
      return;
    }

    final repository = lifecycle.read(appearanceRepositoryProvider);
    state = AppearanceState(
      effectiveChoice: previous.effectiveChoice,
      pendingChoice: choice,
    );
    try {
      await repository.save(choice);
    } catch (_) {
      if (lifecycle.mounted) state = previous;
      rethrow;
    }
    if (lifecycle.mounted) state = AppearanceState(effectiveChoice: choice);
  }
}

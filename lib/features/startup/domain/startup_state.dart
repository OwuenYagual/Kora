import '../../appearance/domain/appearance_choice.dart';

sealed class StartupState {
  AppearanceChoice get appearance;
}

enum StartupBlocked implements StartupState {
  checking,
  readUnavailable,
  writeUnavailable,
  timedOut;

  @override
  AppearanceChoice get appearance => AppearanceChoice.system;
}

final class StartupReady implements StartupState {
  const StartupReady({
    required this.appearance,
    this.appearanceWarning = false,
  });

  @override
  final AppearanceChoice appearance;
  final bool appearanceWarning;
}

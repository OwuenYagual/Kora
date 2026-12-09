import 'appearance_choice.dart';

abstract interface class AppearanceRepository {
  /// Reads the saved preference. Storage errors propagate to the caller.
  Future<AppearancePreferenceRead> read();
}

sealed class AppearancePreferenceRead {
  const AppearancePreferenceRead();
}

final class MissingAppearancePreference extends AppearancePreferenceRead {
  const MissingAppearancePreference();
}

final class SavedAppearancePreference extends AppearancePreferenceRead {
  const SavedAppearancePreference(this.choice);

  final AppearanceChoice choice;
}

final class UnreadableAppearancePreference extends AppearancePreferenceRead {
  const UnreadableAppearancePreference();
}

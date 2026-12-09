import 'appearance_choice.dart';

abstract interface class AppearanceRepository {
  /// Reads the saved preference. Storage errors propagate to the caller.
  Future<AppearancePreferenceRead> read();

  /// Saves the choice and timestamp together. Completes after the local commit.
  Future<void> save(AppearanceChoice choice);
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

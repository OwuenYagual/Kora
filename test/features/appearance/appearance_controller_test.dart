import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/app/kora_app.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/appearance/data/drift_appearance_repository.dart';
import 'package:kora/features/appearance/domain/appearance_choice.dart';
import 'package:kora/features/appearance/domain/appearance_repository.dart';
import 'package:kora/features/appearance/presentation/appearance_controller.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'retains the active choice until the SQLite save commits once',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final stored = DriftAppearanceRepository(() async => database);
      await stored.save(AppearanceChoice.light);
      final repository = _PendingSave(stored.save);
      final container = _readyWithLight(repository);
      final states = <AppearanceState>[];
      container.listen(appearanceControllerProvider, (_, state) {
        states.add(state);
      }, fireImmediately: true);
      final controller = container.read(appearanceControllerProvider.notifier);

      final saving = controller.select(AppearanceChoice.dark);
      expect(states.last.effectiveChoice, AppearanceChoice.light);
      expect(states.last.pendingChoice, AppearanceChoice.dark);
      expect(
        (await stored.read() as SavedAppearancePreference).choice,
        AppearanceChoice.light,
      );

      await controller.select(AppearanceChoice.dark);
      await controller.select(AppearanceChoice.system);
      expect(repository.writes, [AppearanceChoice.dark]);
      repository.allowSave.complete();
      await saving;

      expect(states.map((state) => state.effectiveChoice), [
        AppearanceChoice.light,
        AppearanceChoice.light,
        AppearanceChoice.dark,
      ]);
      expect(states.last.pendingChoice, isNull);
      expect(
        (await stored.read() as SavedAppearancePreference).choice,
        AppearanceChoice.dark,
      );
    },
  );

  testWidgets(
    'System uses the device brightness at commit and follows changes',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.platformBrightnessTestValue = Brightness.light;
      addTearDown(platform.clearPlatformBrightnessTestValue);
      final repository = _PendingSave((_) async {});
      final container = _readyWithLight(repository);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const KoraApp()),
      );

      Brightness visibleBrightness() =>
          Theme.of(tester.element(find.byType(SizedBox).last)).brightness;

      final before = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(before.themeMode, ThemeMode.light);
      expect(visibleBrightness(), Brightness.light);
      final controller = container.read(appearanceControllerProvider.notifier);
      final saving = controller.select(AppearanceChoice.system);
      platform.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      expect(visibleBrightness(), Brightness.light);
      expect(
        container.read(appearanceControllerProvider).pendingChoice,
        AppearanceChoice.system,
      );

      repository.allowSave.complete();
      await saving;
      await tester.pump();
      final confirmed = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(confirmed.themeMode, ThemeMode.system);
      expect(visibleBrightness(), Brightness.dark);

      platform.platformBrightnessTestValue = Brightness.light;
      await tester.pump();
      expect(visibleBrightness(), Brightness.light);
      expect(repository.writes, [AppearanceChoice.system]);
    },
  );
}

ProviderContainer _readyWithLight(AppearanceRepository repository) {
  final container = ProviderContainer(
    overrides: [
      startupControllerProvider.overrideWith(_ReadyStartup.new),
      appearanceRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class _ReadyStartup extends StartupController {
  @override
  StartupState build() =>
      const StartupReady(appearance: AppearanceChoice.light);
}

class _PendingSave implements AppearanceRepository {
  _PendingSave(this._save);

  final Future<void> Function(AppearanceChoice) _save;
  final writes = <AppearanceChoice>[];
  final allowSave = Completer<void>();

  @override
  Future<AppearancePreferenceRead> read() async =>
      const SavedAppearancePreference(AppearanceChoice.light);

  @override
  Future<void> save(AppearanceChoice choice) async {
    writes.add(choice);
    await allowSave.future;
    await _save(choice);
  }
}

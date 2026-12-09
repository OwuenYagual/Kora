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
      final container = _containerWithReady(repository);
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
      final container = _containerWithReady(repository);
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

  test(
    'a failed save retains the choice and duplicate retries commit once',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final stored = DriftAppearanceRepository(() async => database);
      await stored.save(AppearanceChoice.light);
      await database.customStatement('PRAGMA query_only = ON');
      final retryCommit = Completer<void>();
      var attempts = 0;
      final repository = _PendingSave((choice) async {
        if (++attempts > 1) await retryCommit.future;
        await stored.save(choice);
      });
      repository.allowSave.complete();
      final container = _containerWithReady(repository);
      final controller = container.read(appearanceControllerProvider.notifier);
      AppearanceState current() => container.read(appearanceControllerProvider);

      await controller.retry();
      expect(repository.writes, isEmpty);
      await controller.select(AppearanceChoice.dark);
      expect(current().saveStatus, AppearanceSaveStatus.failed);
      expect(current().effectiveChoice, AppearanceChoice.light);
      expect(current().pendingChoice, AppearanceChoice.dark);
      expect(
        (await stored.read() as SavedAppearancePreference).choice,
        AppearanceChoice.light,
      );

      await database.customStatement('PRAGMA query_only = OFF');
      final retry = controller.retry();
      final duplicate = controller.retry();
      expect(current().saveStatus, AppearanceSaveStatus.saving);
      expect(current().effectiveChoice, AppearanceChoice.light);
      expect(current().pendingChoice, AppearanceChoice.dark);
      expect(repository.writes, [AppearanceChoice.dark, AppearanceChoice.dark]);
      retryCommit.complete();
      await Future.wait([retry, duplicate]);

      expect(current().saveStatus, AppearanceSaveStatus.saved);
      expect(current().effectiveChoice, AppearanceChoice.dark);
      expect(current().pendingChoice, isNull);
      expect(
        (await stored.read() as SavedAppearancePreference).choice,
        AppearanceChoice.dark,
      );
      await controller.retry();
      expect(repository.writes, [AppearanceChoice.dark, AppearanceChoice.dark]);
    },
  );

  test(
    'explicit System clears the read warning only after a confirmed save',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final preferences = database.appearancePreference;
      await database
          .into(preferences)
          .insert(
            AppearancePreferenceCompanion.insert(
              mode: 'future-mode',
              updatedAtUtcMs: 123,
            ),
          );
      final original = await database.select(preferences).getSingle();
      final savedAt = DateTime.utc(2026, 12, 9);
      final stored = DriftAppearanceRepository(
        () async => database,
        now: () => savedAt,
      );
      final repository = _PendingSave(stored.save);
      final container = _containerWithReady(
        repository,
        startup: const StartupReady(
          appearance: AppearanceChoice.system,
          appearanceWarning: true,
        ),
      );
      final controller = container.read(appearanceControllerProvider.notifier);
      AppearanceState current() => container.read(appearanceControllerProvider);
      expect(current().appearanceWarning, isTrue);

      await database.customStatement('PRAGMA query_only = ON');
      final saving = controller.select(AppearanceChoice.system);
      expect(current().saveStatus, AppearanceSaveStatus.saving);
      expect(current().appearanceWarning, isTrue);
      expect(await database.select(preferences).getSingle(), original);
      repository.allowSave.complete();
      await saving;

      expect(current().saveStatus, AppearanceSaveStatus.failed);
      expect(current().appearanceWarning, isTrue);
      expect(await database.select(preferences).getSingle(), original);

      await database.customStatement('PRAGMA query_only = OFF');
      final retry = controller.retry();
      expect(current().appearanceWarning, isTrue);
      await retry;

      expect(current().saveStatus, AppearanceSaveStatus.saved);
      expect(current().effectiveChoice, AppearanceChoice.system);
      expect(current().appearanceWarning, isFalse);
      final row = await database.select(preferences).getSingle();
      expect(row.mode, 'system');
      expect(row.updatedAtUtcMs, savedAt.millisecondsSinceEpoch);
    },
  );
}

ProviderContainer _containerWithReady(
  AppearanceRepository repository, {
  StartupReady startup = const StartupReady(appearance: AppearanceChoice.light),
}) {
  final container = ProviderContainer(
    overrides: [
      startupControllerProvider.overrideWith(() => _ReadyStartup(startup)),
      appearanceRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class _ReadyStartup extends StartupController {
  _ReadyStartup(this.startup);

  final StartupReady startup;

  @override
  StartupState build() => startup;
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

import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/app/app_providers.dart';
import 'package:kora/core/storage/app_database.dart';
import 'package:kora/features/startup/data/drift_storage_access.dart';
import 'package:kora/features/startup/domain/startup_state.dart';
import 'package:kora/features/startup/domain/storage_access.dart';
import 'package:kora/features/startup/presentation/startup_controller.dart';

void main() {
  for (final (description, setupSql, expected) in [
    ('a committed probe', null, StartupState.accessConfirmed),
    (
      'a missing probe',
      'DELETE FROM storage_probe',
      StartupState.readUnavailable,
    ),
    (
      'a read-only database',
      'PRAGMA query_only = ON',
      StartupState.writeUnavailable,
    ),
  ]) {
    test('Checking resolves to the result for $description', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      if (setupSql != null) await database.customStatement(setupSql);

      final opening = Completer<AppDatabase>();
      final container = ProviderContainer(
        overrides: [
          storageAccessProvider.overrideWithValue(
            DriftStorageAccess(() => opening.future),
          ),
        ],
      );
      addTearDown(container.dispose);
      final states = <StartupState>[];
      final result = Completer<StartupState>();
      container.listen(startupControllerProvider, (_, next) {
        states.add(next);
        if (next != StartupState.checking) result.complete(next);
      }, fireImmediately: true);

      expect(states, [StartupState.checking]);
      opening.complete(database);
      expect(await result.future, expected);
      expect(states, [StartupState.checking, expected]);
      if (expected == StartupState.accessConfirmed) {
        final probe = await database.select(database.storageProbe).getSingle();
        expect(probe.probeBit, 1);
      }
    });
  }

  test('Checking is retained until the write is confirmed', () async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);
    final result = Completer<StartupState>();
    container.listen(startupControllerProvider, (_, next) {
      if (next != StartupState.checking) result.complete(next);
    });

    await access.waitingForCommit.future;
    expect(container.read(startupControllerProvider), StartupState.checking);
    expect(result.isCompleted, isFalse);
    access.commit.complete(StorageAccessResult.confirmed);
    expect(await result.future, StartupState.accessConfirmed);
  });

  testWidgets('the access check expires at exactly ten seconds', (
    tester,
  ) async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    addTearDown(container.dispose);

    expect(container.read(startupControllerProvider), StartupState.checking);
    await tester.pump(const Duration(milliseconds: 9999));
    expect(container.read(startupControllerProvider), StartupState.checking);
    await tester.pump(const Duration(milliseconds: 1));
    expect(container.read(startupControllerProvider), StartupState.timedOut);

    access.commit.complete(StorageAccessResult.confirmed);
    await tester.pump();
    expect(container.read(startupControllerProvider), StartupState.timedOut);
  });

  for (final (failure, expected) in [
    (StorageAccessResult.readUnavailable, StartupState.readUnavailable),
    (StorageAccessResult.writeUnavailable, StartupState.writeUnavailable),
  ]) {
    testWidgets('an early ${failure.name} keeps its specific cause', (
      tester,
    ) async {
      final access = _PendingWrite();
      final container = ProviderContainer(
        overrides: [storageAccessProvider.overrideWithValue(access)],
      );
      addTearDown(container.dispose);

      expect(container.read(startupControllerProvider), StartupState.checking);
      await tester.pump(const Duration(milliseconds: 9999));
      access.commit.complete(failure);
      await tester.pump();
      expect(container.read(startupControllerProvider), expected);

      await tester.pump(const Duration(milliseconds: 1));
      expect(container.read(startupControllerProvider), expected);
    });
  }

  testWidgets('disposing a pending controller cancels the deadline', (
    tester,
  ) async {
    final access = _PendingWrite();
    final container = ProviderContainer(
      overrides: [storageAccessProvider.overrideWithValue(access)],
    );
    expect(container.read(startupControllerProvider), StartupState.checking);
    container.dispose();
  });
}

class _PendingWrite implements StorageAccess {
  final waitingForCommit = Completer<void>();
  final commit = Completer<StorageAccessResult>();

  @override
  Future<StorageAccessResult> check() {
    waitingForCommit.complete();
    return commit.future;
  }
}

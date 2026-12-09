import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../domain/home_repository.dart';
import '../domain/pet_registry_status.dart';

enum HomeState { loading, confirmedEmpty, queryFailed }

final homeControllerProvider = NotifierProvider<HomeController, HomeState>(
  HomeController.new,
);

class HomeController extends Notifier<HomeState> {
  @override
  HomeState build() {
    final repository = ref.watch(homeRepositoryProvider);
    unawaited(_query(ref, repository));
    return HomeState.loading;
  }

  void retry() {
    if (state != HomeState.queryFailed) return;
    final repository = ref.read(homeRepositoryProvider);
    state = HomeState.loading;
    unawaited(_query(ref, repository));
  }

  Future<void> _query(Ref lifecycle, HomeRepository repository) async {
    final result = await Future<PetRegistryStatus>.sync(
      repository.readRegistryStatus,
    ).catchError((Object _) => PetRegistryStatus.queryFailed);
    if (!lifecycle.mounted) return;
    state = switch (result) {
      PetRegistryStatus.confirmedEmpty => HomeState.confirmedEmpty,
      PetRegistryStatus.queryFailed => HomeState.queryFailed,
    };
  }
}

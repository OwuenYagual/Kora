import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../pets/domain/pet_repository.dart';

final homeControllerProvider = StreamProvider<PetListSnapshot>(
  (ref) => ref.watch(petRepositoryProvider).watchList(),
  retry: (_, _) => null,
);

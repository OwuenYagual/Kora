import 'pet_profile.dart';

abstract interface class PetPhotoSource {
  Future<PetPhotoResult> capture();

  Future<PetPhotoResult> pick();
}

sealed class PetPhotoResult {
  const PetPhotoResult();
}

class PetPhotoSelected extends PetPhotoResult {
  const PetPhotoSelected(this.photo);

  final PetPhoto photo;
}

class PetPhotoCancelled extends PetPhotoResult {
  const PetPhotoCancelled();
}

enum PetPhotoFailureReason { permissionDenied, unavailable, unreadable }

class PetPhotoFailed extends PetPhotoResult {
  const PetPhotoFailed(this.reason);

  final PetPhotoFailureReason reason;
}

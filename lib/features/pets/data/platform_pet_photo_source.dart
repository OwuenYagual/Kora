import 'package:flutter/services.dart';

import '../domain/pet_photo_source.dart';
import '../domain/pet_profile.dart';

class PlatformPetPhotoSource implements PetPhotoSource {
  const PlatformPetPhotoSource();

  static const _channel = MethodChannel('kora/pet_photo');

  @override
  Future<PetPhotoResult> capture() => _select('capture');

  @override
  Future<PetPhotoResult> pick() => _select('pick');

  Future<PetPhotoResult> _select(String method) async {
    try {
      return switch (await _channel.invokeMethod<Object?>(method)) {
        null => const PetPhotoCancelled(),
        {
          'photoJpeg': final Uint8List photo,
          'thumbnailJpeg': final Uint8List thumbnail,
        }
            when photo.isNotEmpty && thumbnail.isNotEmpty =>
          PetPhotoSelected(
            PetPhoto(photoJpeg: photo, thumbnailJpeg: thumbnail),
          ),
        _ => const PetPhotoFailed(PetPhotoFailureReason.unreadable),
      };
    } on PlatformException catch (error) {
      return PetPhotoFailed(switch (error.code) {
        'permissionDenied' => PetPhotoFailureReason.permissionDenied,
        'unreadable' => PetPhotoFailureReason.unreadable,
        _ => PetPhotoFailureReason.unavailable,
      });
    } on MissingPluginException {
      return const PetPhotoFailed(PetPhotoFailureReason.unavailable);
    }
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/features/pets/data/platform_pet_photo_source.dart';
import 'package:kora/features/pets/domain/pet_photo_source.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const channel = MethodChannel('kora/pet_photo');
  const source = PlatformPetPhotoSource();

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  for (final (method, select) in [
    ('capture', source.capture),
    ('pick', source.pick),
  ]) {
    test('$method sends the channel method and returns both JPEGs', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, method);
        expect(call.arguments, isNull);
        return {
          'photoJpeg': Uint8List.fromList([1, 2, 3]),
          'thumbnailJpeg': Uint8List.fromList([4, 5]),
        };
      });
      final selected = await select() as PetPhotoSelected;
      expect(selected.photo.photoJpeg, [1, 2, 3]);
      expect(selected.photo.thumbnailJpeg, [4, 5]);
    });

    test('$method reports a null response as cancellation', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      expect(await select(), isA<PetPhotoCancelled>());
    });
  }

  for (final reason in PetPhotoFailureReason.values) {
    test('maps ${reason.name} to a domain failure', () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: reason.name, message: 'Native failure');
      });
      final failed = await source.capture() as PetPhotoFailed;
      expect(failed.reason, reason);
    });
  }

  test('reports a missing platform handler as unavailable', () async {
    final failed = await source.pick() as PetPhotoFailed;
    expect(failed.reason, PetPhotoFailureReason.unavailable);
  });

  test('reports unknown platform error codes as unavailable', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'unexpected');
    });
    final failed = await source.pick() as PetPhotoFailed;
    expect(failed.reason, PetPhotoFailureReason.unavailable);
  });

  test('reports invalid or incomplete byte pairs as unreadable', () async {
    for (final response in [
      'file.jpg',
      {
        'photoJpeg': Uint8List.fromList([1]),
      },
      {
        'photoJpeg': Uint8List.fromList([1]),
        'thumbnailJpeg': [2],
      },
      {
        'photoJpeg': Uint8List(0),
        'thumbnailJpeg': Uint8List.fromList([2]),
      },
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => response);
      final failed = await source.pick() as PetPhotoFailed;
      expect(failed.reason, PetPhotoFailureReason.unreadable);
    }
  });
}

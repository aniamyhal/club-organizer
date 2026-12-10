import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/core/utils/file_validation.dart';
import 'package:club_organizer/features/materials/providers/materials_provider.dart';

import 'fakes/in_memory_repositories.dart';

void main() {
  late InMemoryMaterialsRepository repository;
  late FakeStorageRepository storage;
  late MaterialsProvider provider;

  setUp(() {
    repository = InMemoryMaterialsRepository();
    storage = FakeStorageRepository();
    provider = MaterialsProvider(
      repository: repository,
      storage: storage,
      currentUid: () => 'uid-1',
    );
    addTearDown(provider.dispose);
  });

  test('завантаження повертає публічний URL і зберігає метадані', () async {
    final bytes = Uint8List.fromList(List.filled(2048, 1));

    final success = await provider.uploadMaterial(
      title: 'План занять',
      originalFileName: 'План занять.pdf',
      bytes: bytes,
      meetingId: 'meeting-1',
      meetingTitle: 'Основи ліплення',
    );

    expect(success, isTrue);
    expect(storage.uploadCount, 1);
    expect(provider.materials, hasLength(1));

    final material = provider.materials.single;
    expect(material.fileName, 'План занять.pdf');
    expect(material.fileSize, 2048);
    expect(
      material.storagePath,
      'users/uid-1/materials/material-1/plan_zanyat.pdf',
    );
    expect(
      material.downloadUrl,
      FakeStorageRepository.publicUrl(material.storagePath),
    );
    expect(storage.files.containsKey(material.storagePath), isTrue);
  });

  test('видалення матеріалу викликає видалення файлу і документа', () async {
    await provider.uploadMaterial(
      title: 'Звіт',
      originalFileName: 'звіт.pdf',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    final material = provider.materials.single;

    final success = await provider.remove(material.id);

    expect(success, isTrue);
    expect(storage.deletedPaths, contains(material.storagePath));
    expect(provider.materials, isEmpty);
    expect(await repository.getAll(), isEmpty);
  });

  test('видалення зустрічі прибирає всі прив’язані матеріали', () async {
    await provider.uploadMaterial(
      title: 'Перший',
      originalFileName: 'first.pdf',
      bytes: Uint8List.fromList([1]),
      meetingId: 'meeting-1',
    );
    await provider.uploadMaterial(
      title: 'Другий',
      originalFileName: 'second.png',
      bytes: Uint8List.fromList([2]),
      meetingId: 'meeting-1',
    );
    await provider.uploadMaterial(
      title: 'Без зустрічі',
      originalFileName: 'other.pdf',
      bytes: Uint8List.fromList([3]),
    );

    final success = await provider.removeByMeetingId('meeting-1');

    expect(success, isTrue);
    expect(provider.materials, hasLength(1));
    expect(await repository.getByMeetingId('meeting-1'), isEmpty);
    expect(storage.deletedPaths, hasLength(2));
  });

  test('валідація перевіряє тип і розмір файлів', () {
    expect(
      validateMaterialFile(fileName: 'virus.exe', sizeBytes: 10),
      contains('Недопустимий тип'),
    );
    expect(
      validateMaterialFile(
        fileName: 'photo.png',
        sizeBytes: materialMaxFileSizeBytes + 1,
      ),
      contains('завеликий'),
    );
    expect(
      validateMaterialFile(fileName: 'photo.png', sizeBytes: 1024),
      isNull,
    );
    expect(
      validateAvatarFile(fileName: 'document.pdf', sizeBytes: 1024),
      contains('PNG або JPG'),
    );
    expect(
      validateAvatarFile(
        fileName: 'avatar.jpg',
        sizeBytes: avatarMaxFileSizeBytes + 1,
      ),
      contains('завеликий'),
    );
  });
}

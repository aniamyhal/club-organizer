import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';

import 'package:club_organizer/features/auth/data/auth_repository.dart';
import 'package:club_organizer/features/auth/providers/auth_provider.dart';
import 'package:club_organizer/features/profile/data/profile_repository.dart';
import 'package:club_organizer/features/profile/models/user_profile.dart';
import 'package:club_organizer/features/profile/providers/profile_provider.dart';

import 'fakes/in_memory_repositories.dart';

class _FakeUser implements User {
  _FakeUser({this.photoURL});

  @override
  final String uid = 'uid-1';

  @override
  final String? displayName = 'Анна Мигаль';

  @override
  final String? email = 'anna@example.com';

  @override
  String? photoURL;

  int reloadCount = 0;

  @override
  Future<void> reload() async {
    reloadCount++;
  }

  @override
  Future<void> updatePhotoURL(String? photoUrl) async {
    photoURL = photoUrl;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuth implements FirebaseAuth {
  _FakeFirebaseAuth(this.user);

  final User? user;

  @override
  User? get currentUser => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this.user);

  final _FakeUser user;

  @override
  Stream<User?> authStateChanges() => Stream<User?>.value(user);

  @override
  User? get currentUser => user;

  @override
  Future<void> updatePhotoUrl(String? url) async {
    final trimmed = url?.trim();
    user.photoURL = trimmed == null || trimmed.isEmpty ? null : trimmed;
    await user.reload();
  }
}

class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository(this.profile);

  UserProfile? profile;
  String? savedPhotoUrl;

  @override
  Future<UserProfile?> getProfile() async => profile;

  @override
  Future<void> save({
    required String firstName,
    required String lastName,
    required String phone,
    String? photoUrl,
  }) async {
    profile = UserProfile(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      photoUrl: photoUrl,
    );
  }

  @override
  Future<void> savePhotoUrl(String? photoUrl) async {
    savedPhotoUrl = photoUrl;
    profile = profile?.copyWith(
      photoUrl: photoUrl,
      clearPhoto: photoUrl == null,
    );
  }
}

Future<ProfileProvider> _createProvider({
  required _FakeProfileRepository repository,
  required FakeStorageRepository storage,
  String? authPhotoUrl,
}) async {
  final user = _FakeUser(photoURL: authPhotoUrl);
  final authRepository = _FakeAuthRepository(user);
  final authProvider = AuthProvider(repository: authRepository);
  addTearDown(authProvider.dispose);
  await pumpEventQueue();
  final provider = ProfileProvider(
    authProvider,
    repository: repository,
    storage: storage,
  );
  addTearDown(provider.dispose);
  await pumpEventQueue();
  return provider;
}

void main() {
  test('updatePhotoUrl(null) передає порожній рядок і перечитує Auth', () async {
    final user = _FakeUser(photoURL: 'https://example.com/old.png');
    final repository = AuthRepository(auth: _FakeFirebaseAuth(user));

    await repository.updatePhotoUrl(null);

    expect(user.photoURL, '');
    expect(user.reloadCount, 1);
  });

  test('removeAvatar очищає фото в Supabase, Firestore і Auth', () async {
    const path = 'users/uid-1/avatar/old.png';
    final storage = FakeStorageRepository();
    storage.files[path] = Uint8List.fromList([1]);
    final photoUrl = FakeStorageRepository.publicUrl(path);
    final repository = _FakeProfileRepository(
      UserProfile(
        firstName: 'Анна',
        lastName: 'Мигаль',
        phone: '',
        photoUrl: photoUrl,
      ),
    );

    final provider = await _createProvider(
      repository: repository,
      storage: storage,
      authPhotoUrl: photoUrl,
    );

    expect(provider.display.photoUrl, photoUrl);

    final success = await provider.removeAvatar();

    expect(success, isTrue);
    expect(storage.deletedPaths, [path]);
    expect(repository.savedPhotoUrl, isNull);
    expect(repository.profile?.photoUrl, isNull);
    expect(provider.display.photoUrl, isNull);
    expect(provider.display.initials, 'АМ');
  });

  test('removeAvatar не видаляє з Supabase зовнішній URL, але очищає фото', () async {
    const externalUrl = 'https://example.com/external.png';
    final storage = FakeStorageRepository();
    final repository = _FakeProfileRepository(
      const UserProfile(
        firstName: 'Анна',
        lastName: 'Мигаль',
        phone: '',
        photoUrl: externalUrl,
      ),
    );

    final provider = await _createProvider(
      repository: repository,
      storage: storage,
      authPhotoUrl: externalUrl,
    );

    final success = await provider.removeAvatar();

    expect(success, isTrue);
    expect(storage.deletedPaths, isEmpty);
    expect(repository.profile?.photoUrl, isNull);
    expect(provider.display.photoUrl, isNull);
    expect(provider.display.initials, 'АМ');
  });
}

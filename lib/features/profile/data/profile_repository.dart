import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

/// Зберігає профіль користувача в `users/{uid}`.
class ProfileRepository {
  ProfileRepository({this.firestore, this.auth});

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _document {
    final uid = (auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Користувач не автентифікований');
    }
    return _db.collection('users').doc(uid);
  }

  /// Читає профіль або `null`, якщо документа ще немає.
  Future<UserProfile?> getProfile() async {
    final snapshot = await _document.get();
    final data = snapshot.data();
    return data == null ? null : UserProfile.fromMap(data);
  }

  /// Зберігає основні поля профілю та `updatedAt`.
  Future<void> save({
    required String firstName,
    required String lastName,
    required String phone,
    String? photoUrl,
  }) {
    return _document.set({
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'phone': phone.trim(),
      'photoUrl': _normalizePhotoUrl(photoUrl),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Оновлює лише фото профілю.
  Future<void> savePhotoUrl(String? photoUrl) {
    return _document.set({
      'photoUrl': _normalizePhotoUrl(photoUrl),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  String? _normalizePhotoUrl(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

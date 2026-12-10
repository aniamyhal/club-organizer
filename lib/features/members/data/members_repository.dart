import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/member.dart';

/// Кидається, коли email учасника вже зайнятий у межах гуртка.
class DuplicateEmailException implements Exception {
  const DuplicateEmailException(this.email);

  final String email;

  @override
  String toString() => 'DuplicateEmailException($email)';
}

/// Контракт сховища учасників.
abstract class MembersRepository {
  Future<List<Member>> getAll();
  Stream<List<Member>> watchAll();

  /// Додає учасника. Кидає [DuplicateEmailException], якщо email зайнятий.
  Future<Member> add(Member member);

  /// Оновлює учасника. Кидає [DuplicateEmailException], якщо email зайнятий.
  Future<void> update(Member member);

  /// Видаляє учасника та в одному batch-записі знімає його
  /// з виконавців усіх завдань.
  Future<void> delete(String id);
}

/// Реалізація поверх `users/{uid}/members` і `users/{uid}/tasks`.
class FirestoreMembersRepository implements MembersRepository {
  FirestoreMembersRepository({this.firestore, this.auth});

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  String get _uid {
    final uid = (auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw StateError('Користувач не автентифікований');
    }
    return uid;
  }

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(_uid);

  CollectionReference<Map<String, dynamic>> get _collection =>
      _userDoc.collection('members');

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _userDoc.collection('tasks');

  @override
  Future<List<Member>> getAll() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs);
  }

  @override
  Stream<List<Member>> watchAll() {
    return _collection.snapshots().map((snapshot) => _sorted(snapshot.docs));
  }

  @override
  Future<Member> add(Member member) async {
    await _ensureUniqueEmail(member.email);
    final document = _collection.doc();
    final created = member.copyWith(id: document.id);
    await document.set({
      ...created.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return created;
  }

  @override
  Future<void> update(Member member) async {
    await _ensureUniqueEmail(member.email, excludeId: member.id);
    await _collection
        .doc(member.id)
        .set(member.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> delete(String id) async {
    final assigned = await _tasks.where('assigneeId', isEqualTo: id).get();

    final batch = _db.batch();
    for (final task in assigned.docs) {
      batch.update(task.reference, {'assigneeId': null, 'assigneeName': null});
    }
    batch.delete(_collection.doc(id));
    await batch.commit();
  }

  Future<void> _ensureUniqueEmail(String email, {String? excludeId}) async {
    final normalized = email.trim().toLowerCase();
    final snapshot = await _collection
        .where('email', isEqualTo: normalized)
        .limit(2)
        .get();
    final hasDuplicate = snapshot.docs.any((doc) => doc.id != excludeId);
    if (hasDuplicate) throw DuplicateEmailException(normalized);
  }

  List<Member> _sorted(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final items = docs
        .map((doc) => Member.fromMap(doc.id, doc.data()))
        .toList();
    items.sort((a, b) {
      final byLastName = a.lastName.toLowerCase().compareTo(
        b.lastName.toLowerCase(),
      );
      if (byLastName != 0) return byLastName;
      return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
    });
    return items;
  }
}

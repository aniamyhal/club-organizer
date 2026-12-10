import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/material_item.dart';

/// Контракт сховища метаданих матеріалів.
abstract class MaterialsRepository {
  Future<List<MaterialItem>> getAll();
  Future<List<MaterialItem>> getByMeetingId(String meetingId);

  /// Генерує id документа до завантаження файлу.
  ///
  /// Це потрібно, щоб шлях у Storage містив `materialId`:
  /// `users/{uid}/materials/{materialId}/{fileName}`.
  String createId();

  Future<MaterialItem> add(MaterialItem material);
  Future<void> delete(String id);
  Future<void> deleteByMeetingId(String meetingId);
}

/// Реалізація поверх `users/{uid}/materials`.
class FirestoreMaterialsRepository implements MaterialsRepository {
  FirestoreMaterialsRepository({this.firestore, this.auth});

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

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('users').doc(_uid).collection('materials');

  @override
  Future<List<MaterialItem>> getAll() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs);
  }

  @override
  Future<List<MaterialItem>> getByMeetingId(String meetingId) async {
    final snapshot = await _collection
        .where('meetingId', isEqualTo: meetingId)
        .get();
    return _sorted(snapshot.docs);
  }

  @override
  String createId() => _collection.doc().id;

  @override
  Future<MaterialItem> add(MaterialItem material) async {
    final document = material.id.isEmpty
        ? _collection.doc()
        : _collection.doc(material.id);
    final created = material.copyWith(id: document.id);
    await document.set(created.toMap());
    return created;
  }

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();

  @override
  Future<void> deleteByMeetingId(String meetingId) async {
    final snapshot = await _collection
        .where('meetingId', isEqualTo: meetingId)
        .get();
    if (snapshot.docs.isEmpty) return;

    final batch = _db.batch();
    for (final document in snapshot.docs) {
      batch.delete(document.reference);
    }
    await batch.commit();
  }

  List<MaterialItem> _sorted(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final items = docs
        .map((doc) => MaterialItem.fromMap(doc.id, doc.data()))
        .toList();
    items.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    return items;
  }
}

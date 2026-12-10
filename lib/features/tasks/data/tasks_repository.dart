import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/task_item.dart';

/// Контракт сховища завдань.
abstract class TasksRepository {
  Future<List<TaskItem>> getAll();
  Stream<List<TaskItem>> watchAll();
  Future<TaskItem> add(TaskItem task);
  Future<void> update(TaskItem task);
  Future<void> delete(String id);

  /// Знімає виконавця з усіх завдань учасника одним batch-записом.
  Future<void> clearAssignee(String memberId);
}

/// Реалізація поверх `users/{uid}/tasks`.
class FirestoreTasksRepository implements TasksRepository {
  FirestoreTasksRepository({this.firestore, this.auth});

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
      _db.collection('users').doc(_uid).collection('tasks');

  @override
  Future<List<TaskItem>> getAll() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs);
  }

  @override
  Stream<List<TaskItem>> watchAll() {
    return _collection.snapshots().map((snapshot) => _sorted(snapshot.docs));
  }

  @override
  Future<TaskItem> add(TaskItem task) async {
    final document = _collection.doc();
    final created = task.copyWith(id: document.id);
    await document.set({
      ...created.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return created;
  }

  @override
  Future<void> update(TaskItem task) {
    return _collection.doc(task.id).set(task.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();

  @override
  Future<void> clearAssignee(String memberId) async {
    final assigned = await _collection
        .where('assigneeId', isEqualTo: memberId)
        .get();
    if (assigned.docs.isEmpty) return;

    final batch = _db.batch();
    for (final task in assigned.docs) {
      batch.update(task.reference, {'assigneeId': null, 'assigneeName': null});
    }
    await batch.commit();
  }

  List<TaskItem> _sorted(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final sorted = [...docs]
      ..sort((a, b) {
        final aCreated = _createdAt(a.data());
        final bCreated = _createdAt(b.data());
        if (aCreated == null && bCreated == null) return 0;
        if (aCreated == null) return -1;
        if (bCreated == null) return 1;
        return bCreated.compareTo(aCreated);
      });
    return sorted.map((doc) => TaskItem.fromMap(doc.id, doc.data())).toList();
  }

  DateTime? _createdAt(Map<String, dynamic> map) {
    final value = map['createdAt'];
    return value is Timestamp ? value.toDate() : null;
  }
}

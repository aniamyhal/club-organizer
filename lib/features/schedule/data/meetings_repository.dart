import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/meeting.dart';

/// Контракт сховища зустрічей.
abstract class MeetingsRepository {
  Future<List<Meeting>> getAll();
  Stream<List<Meeting>> watchAll();
  Future<Meeting> add(Meeting meeting);
  Future<void> update(Meeting meeting);
  Future<void> delete(String id);
}

/// Реалізація поверх `users/{uid}/meetings`.
class FirestoreMeetingsRepository implements MeetingsRepository {
  FirestoreMeetingsRepository({this.firestore, this.auth});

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
      _db.collection('users').doc(_uid).collection('meetings');

  @override
  Future<List<Meeting>> getAll() async {
    final snapshot = await _collection.get();
    return _sorted(snapshot.docs);
  }

  @override
  Stream<List<Meeting>> watchAll() {
    return _collection.snapshots().map((snapshot) => _sorted(snapshot.docs));
  }

  @override
  Future<Meeting> add(Meeting meeting) async {
    final document = _collection.doc();
    final created = meeting.copyWith(id: document.id);
    await document.set({
      ...created.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return created;
  }

  @override
  Future<void> update(Meeting meeting) {
    return _collection
        .doc(meeting.id)
        .set(meeting.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();

  List<Meeting> _sorted(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final items = docs
        .map((doc) => Meeting.fromMap(doc.id, doc.data()))
        .toList();
    items.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return _minutes(a.start).compareTo(_minutes(b.start));
    });
    return items;
  }

  int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;
}

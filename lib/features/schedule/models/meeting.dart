import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/firestore_converters.dart';

const meetingPlaces = <String>[
  'Майстерня 1',
  'Майстерня 2',
  'Виставкова зала',
  'Аудиторія',
];

class Meeting {
  const Meeting({
    required this.id,
    required this.title,
    required this.date,
    required this.start,
    required this.end,
    required this.place,
    required this.participants,
    required this.description,
  });

  final String id;
  final String title;
  final DateTime date;
  final TimeOfDay start;
  final TimeOfDay end;
  final String place;
  final int participants;
  final String description;

  /// Дані документа без `id` і службових полів.
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'date': Timestamp.fromDate(date),
      'start': timeOfDayToFirestore(start),
      'end': timeOfDayToFirestore(end),
      'place': place,
      'participants': participants,
      'description': description,
    };
  }

  /// Відновлює модель із документа Firestore, де `id` — це `doc.id`.
  factory Meeting.fromMap(String id, Map<String, dynamic> map) {
    return Meeting(
      id: id,
      title: (map['title'] as String?)?.trim() ?? '',
      date: dateFromFirestore(map['date']),
      start: timeOfDayFromFirestore(map['start']),
      end: timeOfDayFromFirestore(map['end']),
      place: (map['place'] as String?)?.trim() ?? '',
      participants: (map['participants'] as num?)?.toInt() ?? 0,
      description: (map['description'] as String?)?.trim() ?? '',
    );
  }

  Meeting copyWith({
    String? id,
    String? title,
    DateTime? date,
    TimeOfDay? start,
    TimeOfDay? end,
    String? place,
    int? participants,
    String? description,
  }) {
    return Meeting(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      start: start ?? this.start,
      end: end ?? this.end,
      place: place ?? this.place,
      participants: participants ?? this.participants,
      description: description ?? this.description,
    );
  }
}

import 'package:flutter/material.dart';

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

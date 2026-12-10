import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Перетворює [DateTime] у Firestore [Timestamp].
Timestamp? timestampFromDate(DateTime? value) {
  return value == null ? null : Timestamp.fromDate(value);
}

/// Читає дату з Firestore, підтримуючи [Timestamp], [DateTime] і ISO-рядок.
DateTime dateFromFirestore(Object? value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return fallback ?? DateTime(1970);
}

/// Серіалізує [TimeOfDay] у рядок формату `HH:mm`.
String timeOfDayToFirestore(TimeOfDay value) {
  final hours = value.hour.toString().padLeft(2, '0');
  final minutes = value.minute.toString().padLeft(2, '0');
  return '$hours:$minutes';
}

/// Читає [TimeOfDay] з рядка `HH:mm`.
TimeOfDay timeOfDayFromFirestore(
  Object? value, {
  TimeOfDay fallback = const TimeOfDay(hour: 0, minute: 0),
}) {
  if (value is String) {
    final parts = value.split(':');
    if (parts.length == 2) {
      final hours = int.tryParse(parts[0]);
      final minutes = int.tryParse(parts[1]);
      if (hours != null &&
          minutes != null &&
          hours >= 0 &&
          hours < 24 &&
          minutes >= 0 &&
          minutes < 60) {
        return TimeOfDay(hour: hours, minute: minutes);
      }
    }
  }
  return fallback;
}

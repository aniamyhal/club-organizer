import 'package:flutter/material.dart';

import '../models/meeting.dart';

enum MeetingFilter { all, upcoming, past }

class MeetingsProvider extends ChangeNotifier {
  List<Meeting> _meetings = [];
  bool isLoading = false;
  bool _isLoaded = false;
  MeetingFilter filter = MeetingFilter.upcoming;

  bool get isLoaded => _isLoaded;

  List<Meeting> get allItems => List.unmodifiable(_meetings);

  List<Meeting> get upcomingItems {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = _meetings.where((meeting) {
      final date = DateTime(
        meeting.date.year,
        meeting.date.month,
        meeting.date.day,
      );
      return !date.isBefore(today);
    }).toList()..sort(_compareMeetings);
    return List.unmodifiable(items);
  }

  List<Meeting> get visibleItems {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final items = _meetings.where((meeting) {
      final date = DateTime(
        meeting.date.year,
        meeting.date.month,
        meeting.date.day,
      );
      return switch (filter) {
        MeetingFilter.all => true,
        MeetingFilter.upcoming => !date.isBefore(today),
        MeetingFilter.past => date.isBefore(today),
      };
    }).toList()..sort(_compareMeetings);
    return List.unmodifiable(items);
  }

  static int _compareMeetings(Meeting a, Meeting b) {
    final byDate = DateTime(
      a.date.year,
      a.date.month,
      a.date.day,
    ).compareTo(DateTime(b.date.year, b.date.month, b.date.day));
    if (byDate != 0) return byDate;
    return (a.start.hour * 60 + a.start.minute).compareTo(
      b.start.hour * 60 + b.start.minute,
    );
  }

  Future<void> load() async {
    if (_isLoaded || isLoading) return;
    isLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _meetings = [
      Meeting(
        id: 'meeting-1',
        title: 'Основи ліплення з глини',
        date: today.subtract(const Duration(days: 3)),
        start: const TimeOfDay(hour: 16, minute: 30),
        end: const TimeOfDay(hour: 18, minute: 0),
        place: meetingPlaces[1],
        participants: 8,
        description: 'Знайомство з глиною та базовими техніками ліплення.',
      ),
      Meeting(
        id: 'meeting-2',
        title: 'Кольори та ангоби',
        date: today.subtract(const Duration(days: 1)),
        start: const TimeOfDay(hour: 17, minute: 0),
        end: const TimeOfDay(hour: 18, minute: 30),
        place: meetingPlaces[1],
        participants: 7,
        description: 'Практика роботи з ангобами та кольоровими покриттями.',
      ),
      Meeting(
        id: 'meeting-3',
        title: 'Створюємо власну чашку',
        date: today,
        start: const TimeOfDay(hour: 16, minute: 30),
        end: const TimeOfDay(hour: 18, minute: 0),
        place: meetingPlaces[0],
        participants: 8,
        description: 'Створення чашки вручну з підготовленої глини.',
      ),
      Meeting(
        id: 'meeting-4',
        title: 'Глазурування виробів',
        date: today.add(const Duration(days: 3)),
        start: const TimeOfDay(hour: 16, minute: 30),
        end: const TimeOfDay(hour: 18, minute: 0),
        place: meetingPlaces[1],
        participants: 6,
        description: 'Підготовка виробів і нанесення глазурі.',
      ),
      Meeting(
        id: 'meeting-5',
        title: 'Майстерня кераміки',
        date: today.add(const Duration(days: 8)),
        start: const TimeOfDay(hour: 17, minute: 0),
        end: const TimeOfDay(hour: 18, minute: 30),
        place: meetingPlaces[0],
        participants: 5,
        description: 'Самостійна робота над керамічними виробами.',
      ),
    ];
    _isLoaded = true;
    isLoading = false;
    notifyListeners();
  }

  void add(Meeting meeting) {
    _meetings = [..._meetings, meeting];
    notifyListeners();
  }

  void update(Meeting meeting) {
    _meetings = [
      for (final item in _meetings)
        if (item.id == meeting.id) meeting else item,
    ];
    notifyListeners();
  }

  void remove(String id) {
    _meetings = _meetings.where((meeting) => meeting.id != id).toList();
    notifyListeners();
  }

  void setFilter(MeetingFilter value) {
    if (filter == value) return;
    filter = value;
    notifyListeners();
  }
}

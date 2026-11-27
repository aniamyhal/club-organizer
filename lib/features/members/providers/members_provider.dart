import 'package:flutter/foundation.dart';

import '../models/member.dart';

class MembersProvider extends ChangeNotifier {
  List<Member> _members = [];
  bool isLoading = false;
  bool _isLoaded = false;
  String searchQuery = '';

  List<Member> get members => List.unmodifiable(_members);
  bool get isLoaded => _isLoaded;

  List<Member> get visibleItems {
    final query = searchQuery.trim().toLowerCase();
    final items =
        _members.where((member) {
          return query.isEmpty ||
              member.fullName.toLowerCase().contains(query) ||
              member.email.toLowerCase().contains(query);
        }).toList()..sort((a, b) {
          final byLastName = a.lastName.toLowerCase().compareTo(
            b.lastName.toLowerCase(),
          );
          if (byLastName != 0) return byLastName;
          return a.firstName.toLowerCase().compareTo(b.firstName.toLowerCase());
        });
    return items;
  }

  Future<void> load() async {
    if (_isLoaded || isLoading) return;
    isLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _members = const [
      Member(
        id: 'member-1',
        firstName: 'Марія',
        lastName: 'Коваль',
        email: 'maria.koval@example.com',
        phone: '+380 67 321 45 67',
      ),
      Member(
        id: 'member-2',
        firstName: 'Олексій',
        lastName: 'Бойко',
        email: 'oleksii.boiko@example.com',
        phone: '+380 50 234 56 78',
      ),
      Member(
        id: 'member-3',
        firstName: 'Ірина',
        lastName: 'Лисенко',
        email: 'iryna.lysenko@example.com',
        phone: '+380 63 456 78 90',
      ),
      Member(
        id: 'member-4',
        firstName: 'Данило',
        lastName: 'Шевчук',
        email: 'danylo.shevchuk@example.com',
        phone: '+380 93 567 89 01',
      ),
      Member(
        id: 'member-5',
        firstName: 'Наталія',
        lastName: 'Савчук',
        email: 'nataliia.savchuk@example.com',
        phone: '+380 97 678 90 12',
      ),
      Member(
        id: 'member-6',
        firstName: 'Андрій',
        lastName: 'Петренко',
        email: 'andrii.petrenko@example.com',
        phone: '+380 66 789 01 23',
      ),
      Member(
        id: 'member-7',
        firstName: 'Юлія',
        lastName: 'Ткаченко',
        email: 'yuliia.tkachenko@example.com',
        phone: '+380 99 890 12 34',
      ),
    ];
    _isLoaded = true;
    isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void add(Member member) {
    _members = [..._members, member];
    notifyListeners();
  }

  void update(Member member) {
    _members = [
      for (final item in _members)
        if (item.id == member.id) member else item,
    ];
    notifyListeners();
  }

  void remove(String id) {
    _members = _members.where((member) => member.id != id).toList();
    notifyListeners();
  }

  bool isEmailTaken(String email, {String? excludeId}) {
    final normalizedEmail = email.trim().toLowerCase();
    return _members.any(
      (member) =>
          member.id != excludeId &&
          member.email.trim().toLowerCase() == normalizedEmail,
    );
  }
}

import 'package:flutter/foundation.dart';

import '../models/material_item.dart';

class MaterialsProvider extends ChangeNotifier {
  List<MaterialItem> _materials = [];
  bool isLoading = false;
  bool _isLoaded = false;
  String searchQuery = '';
  MaterialCategory? selectedCategory;
  final Set<String> _removedMeetingIds = {};

  List<MaterialItem> get materials => List.unmodifiable(_materials);
  bool get isLoaded => _isLoaded;

  List<MaterialItem> get visibleItems {
    final query = searchQuery.trim().toLowerCase();
    final items = _materials.where((material) {
      final matchesCategory =
          selectedCategory == null || material.category == selectedCategory;
      final matchesQuery =
          query.isEmpty ||
          material.title.toLowerCase().contains(query) ||
          material.fileName.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
    return List.unmodifiable(items);
  }

  Future<void> load() async {
    if (_isLoaded || isLoading) return;
    isLoading = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 500));

    _materials = [
      MaterialItem(
        id: 'material-1',
        title: 'План занять — квітень.pdf',
        fileName: 'План занять — квітень.pdf',
        fileExtension: 'PDF',
        fileSize: '2,4 МБ',
        uploadedAt: DateTime(2026, 4, 12),
        meetingId: 'meeting-1',
        meetingTitle: 'Основи ліплення з глини',
        category: MaterialCategory.document,
      ),
      MaterialItem(
        id: 'material-2',
        title: 'Роботи учасників.jpg',
        fileName: 'Роботи учасників.jpg',
        fileExtension: 'JPG',
        fileSize: '5,1 МБ',
        uploadedAt: DateTime(2026, 4, 10),
        meetingId: 'meeting-2',
        meetingTitle: 'Кольори та ангоби',
        category: MaterialCategory.image,
      ),
      MaterialItem(
        id: 'material-3',
        title: 'Кольорознавство.pdf',
        fileName: 'Кольорознавство.pdf',
        fileExtension: 'PDF',
        fileSize: '3,8 МБ',
        uploadedAt: DateTime(2026, 4, 8),
        meetingId: 'meeting-2',
        meetingTitle: 'Кольори та ангоби',
        category: MaterialCategory.document,
      ),
      MaterialItem(
        id: 'material-4',
        title: 'Весняний натюрморт.png',
        fileName: 'Весняний натюрморт.png',
        fileExtension: 'PNG',
        fileSize: '2,7 МБ',
        uploadedAt: DateTime(2026, 4, 6),
        meetingId: null,
        meetingTitle: null,
        category: MaterialCategory.image,
      ),
      MaterialItem(
        id: 'material-5',
        title: 'Список матеріалів.docx',
        fileName: 'Список матеріалів.docx',
        fileExtension: 'DOCX',
        fileSize: '620 КБ',
        uploadedAt: DateTime(2026, 4, 4),
        meetingId: 'meeting-3',
        meetingTitle: 'Створюємо власну чашку',
        category: MaterialCategory.document,
      ),
      MaterialItem(
        id: 'material-6',
        title: 'Розклад на травень.pdf',
        fileName: 'Розклад на травень.pdf',
        fileExtension: 'PDF',
        fileSize: '1,2 МБ',
        uploadedAt: DateTime(2026, 4, 28),
        meetingId: null,
        meetingTitle: null,
        category: MaterialCategory.document,
      ),
    ];

    if (_removedMeetingIds.isNotEmpty) {
      _materials = [
        for (final material in _materials)
          if (material.meetingId == null ||
              !_removedMeetingIds.contains(material.meetingId))
            material,
      ];
    }

    _isLoaded = true;
    isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(MaterialCategory? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void add(MaterialItem material) {
    _materials = [..._materials, material];
    notifyListeners();
  }

  void remove(String id) {
    _materials = _materials.where((material) => material.id != id).toList();
    notifyListeners();
  }

  void removeByMeetingId(String meetingId) {
    _removedMeetingIds.add(meetingId);
    _materials = _materials
        .where((material) => material.meetingId != meetingId)
        .toList();
    notifyListeners();
  }
}

import '../../../core/utils/file_validation.dart' as validation;
import '../../../core/utils/firestore_converters.dart';

enum MaterialCategory { document, image }

extension MaterialCategoryLabel on MaterialCategory {
  String get filterLabel => switch (this) {
    MaterialCategory.document => 'Документи',
    MaterialCategory.image => 'Зображення',
  };
}

class MaterialItem {
  const MaterialItem({
    required this.id,
    required this.title,
    required this.fileName,
    required this.fileExtension,
    required this.fileSize,
    required this.uploadedAt,
    required this.meetingId,
    required this.meetingTitle,
    required this.category,
    this.storagePath = '',
    this.downloadUrl = '',
  });

  final String id;
  final String title;

  /// Оригінальна назва файлу, яку бачить користувач.
  final String fileName;
  final String fileExtension;

  /// Розмір файлу в байтах.
  final int fileSize;
  final DateTime uploadedAt;
  final String? meetingId;
  final String? meetingTitle;
  final MaterialCategory category;

  /// Шлях у Supabase Storage без назви bucket-а.
  final String storagePath;

  /// Публічний URL файлу в Supabase Storage.
  final String downloadUrl;

  /// Дані документа без `id`.
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'fileName': fileName,
      'fileExtension': fileExtension,
      'fileSize': fileSize,
      'uploadedAt': timestampFromDate(uploadedAt),
      'meetingId': meetingId,
      'meetingTitle': meetingTitle,
      'category': category.name,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
    };
  }

  /// Відновлює модель із документа Firestore, де `id` — це `doc.id`.
  factory MaterialItem.fromMap(String id, Map<String, dynamic> map) {
    final fileName = (map['fileName'] as String?)?.trim() ?? '';
    final storedExtension = (map['fileExtension'] as String?)?.trim() ?? '';
    final extension = storedExtension.isEmpty
        ? validation.fileExtension(fileName).toUpperCase()
        : storedExtension.toUpperCase();
    final rawCategory = (map['category'] as String?)?.trim();
    return MaterialItem(
      id: id,
      title: (map['title'] as String?)?.trim() ?? fileName,
      fileName: fileName,
      fileExtension: extension,
      fileSize: (map['fileSize'] as num?)?.toInt() ?? 0,
      uploadedAt: dateFromFirestore(map['uploadedAt']),
      meetingId: _nullableString(map['meetingId']),
      meetingTitle: _nullableString(map['meetingTitle']),
      category:
          MaterialCategory.values
              .where((value) => value.name == rawCategory)
              .firstOrNull ??
          (validation.isImageFile(fileName)
              ? MaterialCategory.image
              : MaterialCategory.document),
      storagePath: (map['storagePath'] as String?)?.trim() ?? '',
      downloadUrl: (map['downloadUrl'] as String?)?.trim() ?? '',
    );
  }

  MaterialItem copyWith({
    String? id,
    String? title,
    String? fileName,
    String? fileExtension,
    int? fileSize,
    DateTime? uploadedAt,
    String? meetingId,
    String? meetingTitle,
    MaterialCategory? category,
    String? storagePath,
    String? downloadUrl,
    bool clearMeeting = false,
  }) {
    return MaterialItem(
      id: id ?? this.id,
      title: title ?? this.title,
      fileName: fileName ?? this.fileName,
      fileExtension: fileExtension ?? this.fileExtension,
      fileSize: fileSize ?? this.fileSize,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      meetingId: clearMeeting ? null : meetingId ?? this.meetingId,
      meetingTitle: clearMeeting ? null : meetingTitle ?? this.meetingTitle,
      category: category ?? this.category,
      storagePath: storagePath ?? this.storagePath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
    );
  }

  static String? _nullableString(Object? value) {
    final text = (value as String?)?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}

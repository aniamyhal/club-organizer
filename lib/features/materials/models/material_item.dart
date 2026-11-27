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
  });

  final String id;
  final String title;
  final String fileName;
  final String fileExtension;
  final String fileSize;
  final DateTime uploadedAt;
  final String? meetingId;
  final String? meetingTitle;
  final MaterialCategory category;

  MaterialItem copyWith({
    String? id,
    String? title,
    String? fileName,
    String? fileExtension,
    String? fileSize,
    DateTime? uploadedAt,
    String? meetingId,
    String? meetingTitle,
    MaterialCategory? category,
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
    );
  }
}

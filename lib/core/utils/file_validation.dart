/// Обмеження та перевірки файлів матеріалів і фото профілю.
const int materialMaxFileSizeBytes = 10 * 1024 * 1024;
const int avatarMaxFileSizeBytes = 5 * 1024 * 1024;

const List<String> materialAllowedExtensions = [
  'png',
  'jpg',
  'jpeg',
  'pdf',
  'docx',
];

const List<String> avatarAllowedExtensions = ['png', 'jpg', 'jpeg'];

const Set<String> _imageExtensions = {'png', 'jpg', 'jpeg'};

/// Повертає розширення у нижньому регістрі без крапки.
String fileExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return '';
  return fileName.substring(dot + 1).toLowerCase();
}

bool isImageFile(String fileName) =>
    _imageExtensions.contains(fileExtension(fileName));

String? validateMaterialFile({
  required String fileName,
  required int sizeBytes,
}) {
  final extension = fileExtension(fileName);
  if (extension.isEmpty || !materialAllowedExtensions.contains(extension)) {
    return 'Недопустимий тип файлу. Оберіть PNG, JPG, PDF або DOCX';
  }
  if (sizeBytes <= 0) {
    return 'Файл порожній або не вдалося його прочитати';
  }
  if (sizeBytes > materialMaxFileSizeBytes) {
    return 'Файл завеликий. Максимальний розмір — 10 МБ';
  }
  return null;
}

String? validateAvatarFile({required String fileName, required int sizeBytes}) {
  final extension = fileExtension(fileName);
  if (extension.isEmpty || !avatarAllowedExtensions.contains(extension)) {
    return 'Недопустимий тип файлу. Оберіть PNG або JPG';
  }
  if (sizeBytes <= 0) {
    return 'Файл порожній або не вдалося його прочитати';
  }
  if (sizeBytes > avatarMaxFileSizeBytes) {
    return 'Файл завеликий. Максимальний розмір — 5 МБ';
  }
  return null;
}

/// MIME-тип за розширенням файлу.
String contentTypeForExtension(String extension) {
  return switch (extension.toLowerCase()) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'pdf' => 'application/pdf',
    'docx' =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    _ => 'application/octet-stream',
  };
}

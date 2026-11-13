String? validatePhotoUrl(String? value) {
  final url = value?.trim() ?? '';
  if (url.isEmpty) return 'Вставте посилання на зображення';

  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return 'Посилання має починатися з https://';
  }
  if (url.length > 2000) return 'Посилання занадто довге';
  return null;
}

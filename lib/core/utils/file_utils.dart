/// Форматує розмір файлу в байтах у зрозумілий рядок.
///
/// Приклади: `620 КБ`, `2,4 МБ`, `1,1 ГБ`.
String formatFileSize(int bytes) {
  if (bytes < 0) return '0 Б';
  if (bytes < 1024) return '$bytes Б';

  final kilobytes = bytes / 1024;
  if (kilobytes < 1024) return '${_formatNumber(kilobytes)} КБ';

  final megabytes = kilobytes / 1024;
  if (megabytes < 1024) return '${_formatNumber(megabytes)} МБ';

  final gigabytes = megabytes / 1024;
  return '${_formatNumber(gigabytes)} ГБ';
}

String _formatNumber(double value) {
  final rounded = (value * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1).replaceAll('.', ',');
}

/// Санітизує назву файлу для шляху в Storage.
///
/// Залишає латиницю, цифри та символи `.`, `_`, `-`. Кирилиця
/// транслітерується, пробіли й інші символи замінюються на `_`.
String sanitizeFileName(String originalName, {String fallback = 'file'}) {
  final trimmed = originalName.trim();
  final dot = trimmed.lastIndexOf('.');
  final hasExtension = dot > 0 && dot < trimmed.length - 1;
  final base = hasExtension ? trimmed.substring(0, dot) : trimmed;
  final extension = hasExtension ? trimmed.substring(dot + 1) : '';

  final safeBase = _sanitizePart(base, fallback: fallback);
  final safeExtension = _sanitizePart(extension, fallback: '');
  return safeExtension.isEmpty ? safeBase : '$safeBase.$safeExtension';
}

String _sanitizePart(String value, {required String fallback}) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    final lower = char.toLowerCase();
    if (_isAsciiLetterOrDigit(lower) ||
        lower == '.' ||
        lower == '_' ||
        lower == '-') {
      buffer.write(lower);
      continue;
    }
    final transliterated = _cyrillicToLatin[lower];
    if (transliterated != null) {
      buffer.write(transliterated);
      continue;
    }
    buffer.write('_');
  }

  var result = buffer.toString();
  result = result.replaceAll(RegExp(r'[^a-z0-9._-]'), '_');
  result = result.replaceAll(RegExp(r'_+'), '_');
  result = result.replaceAll(RegExp(r'^[._-]+|[._-]+$'), '');
  if (result.isEmpty) return fallback;
  return result;
}

bool _isAsciiLetterOrDigit(String value) {
  final code = value.codeUnitAt(0);
  return (code >= 97 && code <= 122) || (code >= 48 && code <= 57);
}

const Map<String, String> _cyrillicToLatin = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'h',
  'ґ': 'g',
  'д': 'd',
  'е': 'e',
  'є': 'ye',
  'ж': 'zh',
  'з': 'z',
  'и': 'y',
  'і': 'i',
  'ї': 'yi',
  'й': 'i',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'kh',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'shch',
  'ь': '',
  'ю': 'yu',
  'я': 'ya',
};

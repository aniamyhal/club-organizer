import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Контракт файлового сховища.
///
/// Шляхи передаються без назви bucket-а, наприклад
/// `users/{uid}/materials/{materialId}/file.pdf`.
abstract class StorageRepository {
  /// Завантажує файл і повертає публічний URL.
  Future<String> uploadBytes(String path, Uint8List bytes, String contentType);

  /// Видаляє один файл.
  Future<void> delete(String path);

  /// Видаляє кілька файлів одним запитом.
  Future<void> deleteMany(Iterable<String> paths);

  /// Витягує шлях у bucket-і з публічного URL Supabase.
  ///
  /// Повертає `null`, якщо URL не належить цьому bucket-у.
  String? pathFromPublicUrl(String url);
}

/// Реалізація поверх Supabase Storage.
class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  StorageFileApi get _bucket =>
      _supabase.storage.from(SupabaseConfig.bucketName);

  @override
  Future<String> uploadBytes(
    String path,
    Uint8List bytes,
    String contentType,
  ) async {
    await _bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: false),
    );
    return _bucket.getPublicUrl(path);
  }

  @override
  Future<void> delete(String path) async {
    await _bucket.remove([path]);
  }

  @override
  Future<void> deleteMany(Iterable<String> paths) async {
    final list = paths.where((path) => path.isNotEmpty).toList();
    if (list.isEmpty) return;
    await _bucket.remove(list);
  }

  @override
  String? pathFromPublicUrl(String url) {
    final marker = '/storage/v1/object/public/${SupabaseConfig.bucketName}/';
    final index = url.indexOf(marker);
    if (index < 0) return null;
    final path = Uri.decodeComponent(url.substring(index + marker.length));
    return path.isEmpty ? null : path;
  }
}

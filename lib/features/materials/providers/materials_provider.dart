import 'package:flutter/foundation.dart';

import '../../../core/storage/storage_repository.dart';
import '../../../core/utils/file_utils.dart';
import '../../../core/utils/file_validation.dart';
import '../../../core/utils/storage_error.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/materials_repository.dart';
import '../models/material_item.dart';

class MaterialsProvider extends ChangeNotifier {
  MaterialsProvider({
    required this.repository,
    required this.storage,
    this.auth,
    this.currentUid,
  }) {
    _wasAuthenticated = auth?.isAuthenticated ?? true;
    auth?.addListener(_handleAuthChanged);
  }

  final MaterialsRepository repository;
  final StorageRepository storage;
  final AuthProvider? auth;
  final String? Function()? currentUid;

  List<MaterialItem> _materials = [];
  bool isLoading = false;
  bool isUploading = false;
  bool isSaving = false;
  bool _isLoaded = false;
  bool _wasAuthenticated = true;
  String? _errorMessage;
  String searchQuery = '';
  MaterialCategory? selectedCategory;

  List<MaterialItem> get materials => List.unmodifiable(_materials);
  bool get isLoaded => _isLoaded;
  String? get errorMessage => _errorMessage;

  String? get _uid => currentUid?.call() ?? auth?.currentUser?.uid;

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

  Future<void> load({bool force = false}) async {
    if (isLoading) return;
    if (_isLoaded && !force) return;
    if (auth?.isAuthenticated == false) {
      clear();
      return;
    }

    isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _materials = await repository.getAll();
      _isLoaded = true;
    } catch (error) {
      _errorMessage = storageErrorMessage(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Завантажує файл у Supabase Storage, зберігає метадані у Firestore.
  Future<bool> uploadMaterial({
    required String title,
    required String originalFileName,
    required Uint8List bytes,
    String? meetingId,
    String? meetingTitle,
  }) async {
    if (isUploading) return false;

    final validation = validateMaterialFile(
      fileName: originalFileName,
      sizeBytes: bytes.length,
    );
    if (validation != null) {
      _errorMessage = validation;
      notifyListeners();
      return false;
    }

    final uid = _uid;
    if (uid == null || uid.isEmpty) {
      _errorMessage = 'Користувач не автентифікований';
      notifyListeners();
      return false;
    }

    isUploading = true;
    _errorMessage = null;
    notifyListeners();

    String? uploadedPath;
    try {
      final materialId = repository.createId();
      final extension = fileExtension(originalFileName);
      final safeName = sanitizeFileName(originalFileName);
      final path = 'users/$uid/materials/$materialId/$safeName';
      final downloadUrl = await storage.uploadBytes(
        path,
        bytes,
        contentTypeForExtension(extension),
      );
      uploadedPath = path;

      final material = MaterialItem(
        id: materialId,
        title: title.trim().isEmpty ? originalFileName : title.trim(),
        fileName: originalFileName,
        fileExtension: extension.toUpperCase(),
        fileSize: bytes.length,
        uploadedAt: DateTime.now(),
        meetingId: meetingId,
        meetingTitle: meetingTitle,
        category: isImageFile(originalFileName)
            ? MaterialCategory.image
            : MaterialCategory.document,
        storagePath: path,
        downloadUrl: downloadUrl,
      );
      final created = await repository.add(material);
      _materials = [created, ..._materials];
      return true;
    } catch (error) {
      if (uploadedPath != null) {
        try {
          await storage.delete(uploadedPath);
        } catch (_) {
          // Не залишаємо зайвий файл, але не перекриваємо основну помилку.
        }
      }
      _errorMessage = storageErrorMessage(error);
      return false;
    } finally {
      isUploading = false;
      notifyListeners();
    }
  }

  /// Видаляє файл у Storage і документ у Firestore.
  Future<bool> remove(String id) {
    return _runAction(() async {
      final material = _materials.where((item) => item.id == id).firstOrNull;
      final path = material == null ? null : _storagePath(material);
      if (path != null) await storage.delete(path);
      await repository.delete(id);
      _materials = _materials.where((item) => item.id != id).toList();
    });
  }

  /// Видаляє всі матеріали, прив'язані до зустрічі (FR-10).
  Future<bool> removeByMeetingId(String meetingId) {
    return _runAction(() async {
      final items = await repository.getByMeetingId(meetingId);
      final paths = <String>{};
      for (final material in items) {
        final path = _storagePath(material);
        if (path != null) paths.add(path);
      }
      if (paths.isNotEmpty) await storage.deleteMany(paths);
      await repository.deleteByMeetingId(meetingId);
      _materials = _materials
          .where((material) => material.meetingId != meetingId)
          .toList();
    });
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(MaterialCategory? category) {
    selectedCategory = category;
    notifyListeners();
  }

  /// Очищає дані після виходу з облікового запису (FR-06).
  void clear() {
    _materials = [];
    _isLoaded = false;
    isLoading = false;
    isUploading = false;
    isSaving = false;
    _errorMessage = null;
    searchQuery = '';
    selectedCategory = null;
    notifyListeners();
  }

  void _handleAuthChanged() {
    final signedIn = auth?.isAuthenticated ?? false;
    if (signedIn && !_wasAuthenticated) {
      _wasAuthenticated = true;
      load(force: true);
    } else if (!signedIn && _wasAuthenticated) {
      _wasAuthenticated = false;
      clear();
    }
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    if (isSaving) return false;
    isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _errorMessage = storageErrorMessage(error);
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  String? _storagePath(MaterialItem material) {
    if (material.storagePath.isNotEmpty) return material.storagePath;
    if (material.downloadUrl.isNotEmpty) {
      return storage.pathFromPublicUrl(material.downloadUrl);
    }
    return null;
  }

  @override
  void dispose() {
    auth?.removeListener(_handleAuthChanged);
    super.dispose();
  }
}

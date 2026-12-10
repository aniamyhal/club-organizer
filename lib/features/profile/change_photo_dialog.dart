import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/file_validation.dart';
import '../../core/widgets/primary_button.dart';
import 'providers/profile_provider.dart';

class ChangePhotoDialog extends StatefulWidget {
  const ChangePhotoDialog({super.key, this.photoUrl});

  final String? photoUrl;

  @override
  State<ChangePhotoDialog> createState() => _ChangePhotoDialogState();
}

class _ChangePhotoDialogState extends State<ChangePhotoDialog> {
  Uint8List? _pickedBytes;
  String? _pickedName;
  String? _fileError;
  bool _isSaving = false;

  bool get _canSave => _pickedBytes != null && !_isSaving;

  Future<void> _pickFile() async {
    if (_isSaving) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.custom,
        allowedExtensions: avatarAllowedExtensions,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        if (!mounted) return;
        setState(() => _fileError = 'Не вдалося прочитати файл');
        return;
      }

      final error = validateAvatarFile(
        fileName: file.name,
        sizeBytes: bytes.length,
      );
      if (!mounted) return;
      setState(() {
        if (error == null) {
          _pickedBytes = bytes;
          _pickedName = file.name;
          _fileError = null;
        } else {
          _fileError = error;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _fileError = 'Не вдалося відкрити вибір файлу');
    }
  }

  Future<void> _savePhoto() async {
    final bytes = _pickedBytes;
    final name = _pickedName;
    if (_isSaving || bytes == null || name == null) return;

    setState(() => _isSaving = true);
    try {
      final profile = context.read<ProfileProvider>();
      final success = await profile.uploadAvatar(
        bytes: bytes,
        fileName: name,
        contentType: contentTypeForExtension(fileExtension(name)),
      );
      if (!mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              profile.errorMessage ?? 'Не вдалося оновити фото профілю',
            ),
          ),
        );
        return;
      }

      final url = profile.display.photoUrl;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context, url);
      messenger.showSnackBar(
        const SnackBar(content: Text('Фото профілю оновлено')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildPreview() {
    final bytes = _pickedBytes;
    if (bytes != null) {
      return ClipOval(
        child: Image.memory(bytes, width: 96, height: 96, fit: BoxFit.cover),
      );
    }

    final currentUrl = widget.photoUrl?.trim();
    if (currentUrl != null && currentUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          currentUrl,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
          errorBuilder: (context, error, stackTrace) => _previewPlaceholder(),
        ),
      );
    }

    return _previewPlaceholder();
  }

  Widget _previewPlaceholder() {
    return Container(
      width: 96,
      height: 96,
      decoration: const BoxDecoration(
        color: AppColors.rail,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: AppColors.muted, size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _pickedBytes;
    final name = _pickedName;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 480),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
        contentPadding: const EdgeInsets.all(24),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actionsAlignment: MainAxisAlignment.end,
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Фото профілю',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Закрити',
              onPressed: _isSaving ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: _buildPreview()),
              const SizedBox(height: 20),
              const Text(
                'Оберіть зображення PNG або JPG розміром до 5 МБ.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              if (bytes != null && name != null) ...[
                const SizedBox(height: 12),
                Text(
                  '$name · ${formatFileSize(bytes.length)}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
              if (_fileError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _fileError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],
              if (_isSaving) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(minHeight: 4),
                const SizedBox(height: 8),
                const Text(
                  'Завантаження фото…',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _pickFile,
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  bytes == null ? 'Обрати файл' : 'Обрати інший файл',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Скасувати'),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 112,
            child: PrimaryButton(
              label: 'Зберегти',
              onPressed: _canSave ? _savePhoto : null,
              isLoading: _isSaving,
            ),
          ),
        ],
      ),
    );
  }
}

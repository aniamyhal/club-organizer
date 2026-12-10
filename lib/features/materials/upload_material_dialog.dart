import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/file_validation.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../schedule/models/meeting.dart';
import '../schedule/providers/meetings_provider.dart';
import 'providers/materials_provider.dart';

class UploadMaterialDialog extends StatefulWidget {
  const UploadMaterialDialog({super.key});

  @override
  State<UploadMaterialDialog> createState() => _UploadMaterialDialogState();
}

class _UploadMaterialDialogState extends State<UploadMaterialDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  _PickedFile? _pickedFile;
  String? _fileError;
  String? _meetingId;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (context.read<MaterialsProvider>().isUploading) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true,
        type: FileType.custom,
        allowedExtensions: materialAllowedExtensions,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        if (!mounted) return;
        setState(() {
          _pickedFile = null;
          _fileError = 'Не вдалося прочитати файл';
        });
        return;
      }

      final error = validateMaterialFile(
        fileName: file.name,
        sizeBytes: bytes.length,
      );
      if (!mounted) return;
      setState(() {
        if (error == null) {
          _pickedFile = _PickedFile(name: file.name, bytes: bytes);
          _fileError = null;
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = file.name;
          }
        } else {
          _fileError = error;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _fileError = 'Не вдалося відкрити вибір файлу');
    }
  }

  Future<void> _save(List<Meeting> meetings) async {
    final provider = context.read<MaterialsProvider>();
    if (provider.isUploading) return;

    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    final picked = _pickedFile;
    if (picked == null) {
      setState(() => _fileError = 'Оберіть файл для завантаження');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final meeting = meetings.where((item) => item.id == _meetingId).firstOrNull;
    final success = await provider.uploadMaterial(
      title: _titleController.text.trim(),
      originalFileName: picked.name,
      bytes: picked.bytes,
      meetingId: meeting?.id,
      meetingTitle: meeting?.title,
    );
    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Не вдалося завантажити матеріал',
          ),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Матеріал завантажено')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetings = context.watch<MeetingsProvider>().allItems;
    final uploading = context.watch<MaterialsProvider>().isUploading;
    final selectedMeetingId =
        meetings.any((meeting) => meeting.id == _meetingId) ? _meetingId : null;

    return PopScope(
      canPop: !uploading,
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
                'Завантажити матеріал',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Закрити',
              onPressed: uploading ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FilePickerBox(
                    picked: _pickedFile,
                    enabled: !uploading,
                    onTap: _pickFile,
                  ),
                  if (uploading) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(minHeight: 4),
                    const SizedBox(height: 8),
                    const Text(
                      'Завантаження файлу…',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  if (_fileError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _fileError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Назва матеріалу',
                    controller: _titleController,
                    enabled: !uploading,
                    autovalidateMode: _autovalidateMode,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Введіть назву матеріалу'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedMeetingId ?? '',
                    isExpanded: true,
                    itemHeight: 48,
                    menuMaxHeight: 240,
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: AppColors.muted,
                    ),
                    autovalidateMode: _autovalidateMode,
                    decoration: const InputDecoration(
                      labelText: 'Прив\'язати до зустрічі',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text(
                          'Без прив\'язки',
                          style: TextStyle(color: AppColors.text, fontSize: 14),
                        ),
                      ),
                      for (final meeting in meetings)
                        DropdownMenuItem(
                          value: meeting.id,
                          child: Text(
                            meeting.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                            ),
                          ),
                        ),
                    ],
                    onChanged: uploading
                        ? null
                        : (value) => setState(
                            () => _meetingId = value == null || value.isEmpty
                                ? null
                                : value,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: uploading ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Скасувати'),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 160,
            child: PrimaryButton(
              label: 'Завантажити',
              onPressed: () => _save(meetings),
              isLoading: uploading,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilePickerBox extends StatelessWidget {
  const _FilePickerBox({
    required this.picked,
    required this.enabled,
    required this.onTap,
  });

  final _PickedFile? picked;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final file = picked;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.scaffold,
        borderRadius: BorderRadius.circular(16),
      ),
      child: CustomPaint(
        painter: const _DashedBorderPainter(color: AppColors.border),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: double.infinity,
              height: 164,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      file == null
                          ? Icons.cloud_upload_outlined
                          : Icons.insert_drive_file_outlined,
                      size: 34,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      file?.name ?? 'Оберіть файл для завантаження',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      file == null
                          ? 'PNG, JPG, PDF, DOCX до 10 МБ'
                          : '${fileExtension(file.name).toUpperCase()} · '
                                '${formatFileSize(file.bytes.length)} · '
                                'натисніть, щоб обрати інший',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickedFile {
  const _PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  static const _radius = 16.0;
  static const _dashLength = 6.0;
  static const _gapLength = 4.0;
  static const _strokeWidth = 1.4;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(_radius),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = distance + _dashLength > metric.length
            ? metric.length
            : distance + _dashLength;
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + _gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

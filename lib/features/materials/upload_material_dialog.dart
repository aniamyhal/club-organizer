import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../schedule/models/meeting.dart';
import '../schedule/providers/meetings_provider.dart';
import 'models/material_item.dart';
import 'providers/materials_provider.dart';

class UploadMaterialDialog extends StatefulWidget {
  const UploadMaterialDialog({super.key});

  @override
  State<UploadMaterialDialog> createState() => _UploadMaterialDialogState();
}

class _UploadMaterialDialogState extends State<UploadMaterialDialog> {
  static const _demoFiles = <_DemoFile>[
    _DemoFile(
      fileName: 'весняна-виставка.jpg',
      extension: 'JPG',
      size: '4,8 МБ',
      category: MaterialCategory.image,
    ),
    _DemoFile(
      fileName: 'конспект-заняття.pdf',
      extension: 'PDF',
      size: '1,5 МБ',
      category: MaterialCategory.document,
    ),
    _DemoFile(
      fileName: 'список-інструментів.docx',
      extension: 'DOCX',
      size: '620 КБ',
      category: MaterialCategory.document,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  int _demoIndex = -1;
  String? _meetingId;

  _DemoFile? get _selectedDemo =>
      _demoIndex < 0 ? null : _demoFiles[_demoIndex];

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _cycleDemoFile() {
    setState(() {
      _demoIndex = (_demoIndex + 1) % _demoFiles.length;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = _demoFiles[_demoIndex].fileName;
      }
    });
    if (_autovalidateMode != AutovalidateMode.disabled) {
      _formKey.currentState?.validate();
    }
  }

  void _save(List<Meeting> meetings) {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final demo = _selectedDemo ?? _demoFiles.first;
    final meeting = meetings.where((item) => item.id == _meetingId).firstOrNull;
    final material = MaterialItem(
      id: 'material-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      fileName: demo.fileName,
      fileExtension: demo.extension,
      fileSize: demo.size,
      uploadedAt: DateTime.now(),
      meetingId: meeting?.id,
      meetingTitle: meeting?.title,
      category: demo.category,
    );
    context.read<MaterialsProvider>().add(material);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Матеріал завантажено')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meetings = context.watch<MeetingsProvider>().allItems;
    final selectedMeetingId =
        meetings.any((meeting) => meeting.id == _meetingId) ? _meetingId : null;

    return AlertDialog(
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
            onPressed: () => Navigator.pop(context),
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
              children: [
                _DemoFilePicker(selected: _selectedDemo, onTap: _cycleDemoFile),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Назва матеріалу',
                  controller: _titleController,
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
                  onChanged: (value) => setState(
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
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          child: const Text('Скасувати'),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: () => _save(meetings),
          child: const Text('Завантажити', softWrap: false),
        ),
      ],
    );
  }
}

class _DemoFilePicker extends StatelessWidget {
  const _DemoFilePicker({required this.selected, required this.onTap});

  final _DemoFile? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
            onTap: onTap,
            child: SizedBox(
              width: double.infinity,
              height: 164,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected == null
                          ? Icons.cloud_upload_outlined
                          : Icons.insert_drive_file_outlined,
                      size: 34,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selected?.fileName ?? 'Оберіть демо-файл для додавання',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      selected == null
                          ? 'PNG, JPG, PDF, DOCX до 10 МБ'
                          : '${selected!.extension} · ${selected!.size} · '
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

class _DemoFile {
  const _DemoFile({
    required this.fileName,
    required this.extension,
    required this.size,
    required this.category,
  });

  final String fileName;
  final String extension;
  final String size;
  final MaterialCategory category;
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

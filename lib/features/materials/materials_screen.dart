import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/uk_date.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/page_body.dart';
import '../../core/widgets/primary_button.dart';
import '../schedule/providers/meetings_provider.dart';
import 'models/material_item.dart';
import 'providers/materials_provider.dart';
import 'upload_material_dialog.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final materials = context.read<MaterialsProvider>();
      final meetings = context.read<MeetingsProvider>();
      if (!materials.isLoaded && !materials.isLoading) materials.load();
      if (!meetings.isLoaded && !meetings.isLoading) meetings.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openUploadDialog() async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => const UploadMaterialDialog(),
    );
  }

  Future<void> _confirmDelete(MaterialItem material) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.progressBadge,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
        title: const Text('Видалити матеріал?'),
        content: Text(
          'Матеріал «${material.fileName}» буде видалено з органайзера. '
          'Цю дію не можна скасувати.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<MaterialsProvider>();
    final success = await provider.remove(material.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Матеріал видалено'
                : provider.errorMessage ?? 'Не вдалося видалити матеріал',
          ),
        ),
      );
  }

  Future<void> _download(MaterialItem material) async {
    final url = material.downloadUrl;
    final uri = url.isEmpty ? null : Uri.tryParse(url);
    if (uri == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Файл недоступний для завантаження')),
        );
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted || opened) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Не вдалося відкрити файл')),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Не вдалося відкрити файл')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildToolbar(),
          const SizedBox(height: 20),
          Consumer<MaterialsProvider>(
            builder: (context, provider, child) {
              if (provider.isLoading) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (provider.materials.isEmpty && provider.errorMessage != null) {
                return ErrorState(
                  message: provider.errorMessage!,
                  onRetry: () => provider.load(force: true),
                );
              }

              final materials = provider.visibleItems;
              if (materials.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Text(
                      provider.materials.isEmpty
                          ? 'Матеріалів ще немає'
                          : 'Матеріалів не знайдено',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 960
                      ? 3
                      : constraints.maxWidth >= 600
                      ? 2
                      : 1;
                  return GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 300,
                    ),
                    itemCount: materials.length,
                    itemBuilder: (context, index) => _MaterialCard(
                      material: materials[index],
                      onDownload: () => _download(materials[index]),
                      onDelete: () => _confirmDelete(materials[index]),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final searchWidth = constraints.maxWidth < 300
            ? constraints.maxWidth
            : 300.0;
        final search = SizedBox(
          width: searchWidth,
          child: AppTextField(
            label: 'Пошук матеріалів',
            controller: _searchController,
            keyboardType: TextInputType.text,
            suffixIcon: const Icon(Icons.search),
            onChanged: context.read<MaterialsProvider>().setSearchQuery,
          ),
        );
        final filters = Consumer<MaterialsProvider>(
          builder: (context, provider, child) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MaterialFilterChip(
                label: 'Усі',
                selected: provider.selectedCategory == null,
                onSelected: () => provider.setCategoryFilter(null),
              ),
              for (final category in MaterialCategory.values)
                _MaterialFilterChip(
                  label: category.filterLabel,
                  selected: provider.selectedCategory == category,
                  onSelected: () => provider.setCategoryFilter(category),
                ),
            ],
          ),
        );
        final upload = SizedBox(
          width: 168,
          child: PrimaryButton(
            label: 'Завантажити',
            icon: Icons.file_upload_outlined,
            onPressed: _openUploadDialog,
          ),
        );

        if (constraints.maxWidth >= 900) {
          return Row(
            children: [
              search,
              const SizedBox(width: 16),
              Expanded(child: filters),
              const SizedBox(width: 16),
              upload,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            search,
            const SizedBox(height: 12),
            filters,
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerRight, child: upload),
          ],
        );
      },
    );
  }
}

class _MaterialFilterChip extends StatelessWidget {
  const _MaterialFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: true,
      onSelected: (_) => onSelected(),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.material,
    required this.onDownload,
    required this.onDelete,
  });

  final MaterialItem material;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 100,
            color: _panelColor(material.fileExtension),
            alignment: Alignment.center,
            child: Icon(
              _fileIcon(material.fileExtension),
              size: 42,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    material.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${material.fileExtension} · '
                    '${formatFileSize(material.fileSize)} · '
                    '${_formatDate(material.uploadedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  if (material.meetingTitle != null &&
                      material.meetingTitle!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            material.meetingTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Завантажити',
                          visualDensity: VisualDensity.compact,
                          onPressed: onDownload,
                          icon: const Icon(Icons.download_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Видалити',
                          visualDensity: VisualDensity.compact,
                          onPressed: onDelete,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color _panelColor(String extension) {
  return switch (extension.toUpperCase()) {
    'PDF' => AppColors.primaryContainer,
    'JPG' || 'JPEG' => AppColors.newBadge,
    'PNG' => AppColors.doneBadge,
    _ => AppColors.blueBadge,
  };
}

IconData _fileIcon(String extension) {
  return switch (extension.toUpperCase()) {
    'PDF' => Icons.picture_as_pdf_outlined,
    'JPG' || 'JPEG' || 'PNG' => Icons.image_outlined,
    'DOC' || 'DOCX' => Icons.description_outlined,
    _ => Icons.insert_drive_file_outlined,
  };
}

String _formatDate(DateTime date) {
  return '${date.day} ${ukMonthsGenitive[date.month - 1]}';
}

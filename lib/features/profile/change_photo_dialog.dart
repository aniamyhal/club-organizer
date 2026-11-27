import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import 'photo_url_validator.dart';
import 'providers/profile_provider.dart';

class ChangePhotoDialog extends StatefulWidget {
  const ChangePhotoDialog({super.key, this.photoUrl});

  final String? photoUrl;

  @override
  State<ChangePhotoDialog> createState() => _ChangePhotoDialogState();
}

class _ChangePhotoDialogState extends State<ChangePhotoDialog> {
  static const _photoUrls = <String>[
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=300&h=300&fit=crop',
    'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=300&h=300&fit=crop',
    'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=300&h=300&fit=crop',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=300&h=300&fit=crop',
    'https://images.unsplash.com/photo-1501196354995-cbb51c65aaea?w=300&h=300&fit=crop',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=300&h=300&fit=crop',
  ];

  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  Timer? _previewTimer;
  String? _previewUrl;
  String? _reportedPreviewUrl;
  bool _previewLoaded = false;
  bool _previewFailed = false;
  bool _isSaving = false;

  bool get _isUrlValid => validatePhotoUrl(_urlController.text) == null;
  bool get _canSave => _isUrlValid && _previewLoaded && !_isSaving;

  @override
  void initState() {
    super.initState();
    _urlController.text = widget.photoUrl ?? '';
    if (_isUrlValid) _queuePreview(_urlController.text);
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _urlController.dispose();
    super.dispose();
  }

  void _onUrlChanged(String value) {
    _previewTimer?.cancel();
    _reportedPreviewUrl = null;
    setState(() {
      _previewUrl = null;
      _previewLoaded = false;
      _previewFailed = false;
    });
    if (validatePhotoUrl(value) == null) _queuePreview(value);
  }

  void _queuePreview(String value) {
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted || value != _urlController.text) return;
      setState(() {
        _previewUrl = value;
        _previewLoaded = false;
        _previewFailed = false;
      });
    });
  }

  void _selectPhoto(String url) {
    _urlController.value = TextEditingValue(
      text: url,
      selection: TextSelection.collapsed(offset: url.length),
    );
    _onUrlChanged(url);
  }

  void _reportPreviewResult(String url, {required bool loaded}) {
    if (_reportedPreviewUrl == url) return;
    _reportedPreviewUrl = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _previewUrl != url) return;
      setState(() {
        _previewLoaded = loaded;
        _previewFailed = !loaded;
      });
    });
  }

  Future<void> _savePhoto() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate() || !_previewLoaded) return;
    setState(() => _isSaving = true);
    try {
      final newUrl = _urlController.text.trim();
      final profile = context.read<ProfileProvider>();
      final success = await profile.updatePhotoUrl(newUrl);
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
      final messenger = ScaffoldMessenger.of(context);
      // Передаємо збережений URL назад у ProfileScreen
      Navigator.pop(context, newUrl);
      messenger.showSnackBar(
        const SnackBar(content: Text('Фото профілю оновлено')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildPreview() {
    final url = _previewUrl;
    if (!_isUrlValid || url == null) {
      return _previewPlaceholder();
    }
    if (_previewFailed) {
      return Container(
        width: 96,
        height: 96,
        decoration: const BoxDecoration(
          color: AppColors.rail,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'Не вдалося завантажити зображення',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: AppColors.muted),
          ),
        ),
      );
    }
    return ClipOval(
      child: Image.network(
        url,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        loadingBuilder: (context, child, progress) {
          if (progress == null) {
            _reportPreviewResult(url, loaded: true);
            return child;
          }
          return SizedBox(
            width: 96,
            height: 96,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                  value: progress.expectedTotalBytes == null
                      ? null
                      : progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!,
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          _reportPreviewResult(url, loaded: false);
          return const SizedBox(width: 96, height: 96);
        },
      ),
    );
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
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 520),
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
          width: 520,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Оберіть зображення',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final url in _photoUrls)
                        _PhotoThumbnail(
                          url: url,
                          selected: _urlController.text == url,
                          onTap: _isSaving ? null : () => _selectPhoto(url),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Або вставте посилання на зображення',
                    controller: _urlController,
                    enabled: !_isSaving,
                    validator: validatePhotoUrl,
                    onChanged: _onUrlChanged,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Попередній перегляд',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Center(child: _buildPreview()),
                ],
              ),
            ),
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

class _PhotoThumbnail extends StatelessWidget {
  const _PhotoThumbnail({
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: ClipOval(
          child: Image.network(
            url,
            fit: BoxFit.cover,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (context, error, stackTrace) => Container(
              color: AppColors.rail,
              alignment: Alignment.center,
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 20,
                color: AppColors.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

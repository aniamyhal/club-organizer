import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/page_body.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/auth_form_utils.dart';
import '../auth/data/user_display.dart';
import '../auth/providers/auth_provider.dart';
import 'change_password_dialog.dart';
import 'change_photo_dialog.dart';
import 'providers/profile_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;
  bool _isDeletingPhoto = false;

  Future<void> _changePhoto(UserDisplay display) async {
    await showDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      barrierDismissible: false,
      builder: (context) => ChangePhotoDialog(photoUrl: display.photoUrl),
    );
  }

  Future<void> _deletePhoto(UserDisplay display) async {
    if (_isDeletingPhoto ||
        display.photoUrl == null ||
        display.photoUrl!.isEmpty) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Видалити фото профілю?'),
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

    final profile = context.read<ProfileProvider>();
    setState(() => _isDeletingPhoto = true);
    try {
      final success = await profile.updatePhotoUrl(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Фото видалено'
                : profile.errorMessage ?? 'Не вдалося видалити фото',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeletingPhoto = false);
    }
  }

  Future<void> _confirmSignOut() async {
    if (_isSigningOut) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Вийти з акаунту?',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Ви завжди можете увійти знову зі своєю електронною поштою.',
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
            child: const Text('Вийти'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    setState(() => _isSigningOut = true);
    final success = await auth.logout();
    if (!mounted) return;
    setState(() => _isSigningOut = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Не вдалося вийти з акаунту'),
        ),
      );
      return;
    }
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final display = context.watch<ProfileProvider>().display;

    return PageBody(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 900;
          final profile = _ProfileCard(
            display: display,
            onChangePhoto: () => _changePhoto(display),
            onDeletePhoto: () => _deletePhoto(display),
            isDeletingPhoto: _isDeletingPhoto,
          );
          final details = _ProfileDetails(
            display: display,
            onSignOut: _confirmSignOut,
            isSigningOut: _isSigningOut,
          );
          return narrow
              ? Column(children: [profile, const SizedBox(height: 20), details])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 300, child: profile),
                    const SizedBox(width: 24),
                    Expanded(child: details),
                  ],
                );
        },
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.display,
    required this.onChangePhoto,
    required this.onDeletePhoto,
    required this.isDeletingPhoto,
  });

  final UserDisplay display;
  final VoidCallback onChangePhoto;
  final VoidCallback onDeletePhoto;
  final bool isDeletingPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            customBorder: const CircleBorder(),
            onTap: onChangePhoto,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  initials: display.initials,
                  photoUrl: display.photoUrl,
                  radius: 56,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.photo_camera_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            display.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            display.email,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          const _RoleBadge(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: onChangePhoto,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Змінити фото'),
          ),
          TextButton(
            onPressed:
                isDeletingPhoto ||
                    display.photoUrl == null ||
                    display.photoUrl!.isEmpty
                ? null
                : onDeletePhoto,
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: isDeletingPhoto
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.danger,
                    ),
                  )
                : const Text(
                    'Видалити фото',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Text(
        'Керівник гуртка',
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProfileDetails extends StatefulWidget {
  const _ProfileDetails({
    required this.display,
    required this.onSignOut,
    required this.isSigningOut,
  });

  final UserDisplay display;
  final VoidCallback onSignOut;
  final bool isSigningOut;

  @override
  State<_ProfileDetails> createState() => _ProfileDetailsState();
}

class _ProfileDetailsState extends State<_ProfileDetails> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  late String _syncedFirstName;
  late String _syncedLastName;
  late String _syncedEmail;

  @override
  void initState() {
    super.initState();
    _syncFields(widget.display);
  }

  @override
  void didUpdateWidget(covariant _ProfileDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isPristine) _syncFields(widget.display);
  }

  bool get _isPristine =>
      _firstNameController.text == _syncedFirstName &&
      _lastNameController.text == _syncedLastName &&
      _emailController.text == _syncedEmail;

  void _syncFields(UserDisplay display) {
    _firstNameController.text = display.firstName;
    _lastNameController.text = display.lastName;
    _emailController.text = display.email;
    _syncedFirstName = display.firstName;
    _syncedLastName = display.lastName;
    _syncedEmail = display.email;
  }

  Future<void> _saveChanges() async {
    final profile = context.read<ProfileProvider>();
    if (profile.isSaving) return;
    setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final success = await profile.saveProfile(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
    );
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(profile.errorMessage ?? 'Не вдалося зберегти зміни'),
        ),
      );
      return;
    }
    setState(() {
      _syncedFirstName = _firstNameController.text.trim();
      _syncedLastName = _lastNameController.text.trim();
      _syncedEmail = _emailController.text.trim();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Зміни збережено')));
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final isSaving = profile.isSaving;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Особисті дані',
          trailing: const Icon(
            Icons.contact_page_outlined,
            color: AppColors.primary,
            size: 20,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: _autovalidateMode,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Оновіть контактну інформацію профілю',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 520;
                    final firstName = AppTextField(
                      label: "Ім'я",
                      controller: _firstNameController,
                      enabled: !isSaving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? "Введіть ім'я"
                          : null,
                    );
                    final lastName = AppTextField(
                      label: 'Прізвище',
                      controller: _lastNameController,
                      enabled: !isSaving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введіть прізвище'
                          : null,
                    );
                    final email = AppTextField(
                      label: 'Електронна пошта',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !isSaving,
                      validator: validateEmail,
                    );
                    final phone = AppTextField(
                      label: 'Телефон',
                      hintText: '+380 67 456 78 90',
                      keyboardType: TextInputType.phone,
                      controller: _phoneController,
                      enabled: !isSaving,
                    );
                    if (narrow) {
                      return Column(
                        children: [
                          firstName,
                          const SizedBox(height: 16),
                          lastName,
                          const SizedBox(height: 16),
                          email,
                          const SizedBox(height: 16),
                          phone,
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: firstName),
                            const SizedBox(width: 16),
                            Expanded(child: lastName),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: email),
                            const SizedBox(width: 16),
                            Expanded(child: phone),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 180,
                    child: PrimaryButton(
                      label: 'Зберегти зміни',
                      onPressed: _saveChanges,
                      isLoading: isSaving,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _SecurityCard(
          enabled: !isSaving,
          onChangePassword: () => showDialog<void>(
            context: context,
            barrierColor: Colors.black54,
            barrierDismissible: false,
            builder: (context) => const ChangePasswordDialog(),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.isSigningOut ? null : widget.onSignOut,
            icon: widget.isSigningOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.danger,
                    ),
                  )
                : const Icon(Icons.logout, size: 20),
            label: const Text('Вийти з облікового запису'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton(
              onPressed: () async {
                await Sentry.captureException(
                  Exception('Тестовий виняток Sentry.io'),
                );
              },
              child: const Text('Тест Sentry.io'),
            ),
          ),
        ],
      ],
    );
  }
}

class _SecurityCard extends StatelessWidget {
  const _SecurityCard({required this.onChangePassword, required this.enabled});

  final VoidCallback onChangePassword;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final title = Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.lock_outline, color: AppColors.primary, size: 20),
              SizedBox(width: 10),
              Text(
                'Безпека',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          );
          final subtitle = const Text(
            'Пароль облікового запису та захист даних',
            style: TextStyle(color: AppColors.muted),
          );
          final action = OutlinedButton(
            onPressed: enabled ? onChangePassword : null,
            child: const Text('Змінити пароль'),
          );
          if (constraints.maxWidth < 420) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 8),
                subtitle,
                const SizedBox(height: 16),
                action,
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, const SizedBox(height: 6), subtitle],
                ),
              ),
              const SizedBox(width: 16),
              action,
            ],
          );
        },
      ),
    );
  }
}

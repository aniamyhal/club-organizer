import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/page_body.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/auth_form_utils.dart';
import '../auth/data/auth_repository.dart';
import '../auth/data/user_display.dart';
import 'change_password_dialog.dart';
import 'change_photo_dialog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authRepository = AuthRepository();
  late final Stream<User?> _userChanges = _authRepository.userChanges();
  bool _isSigningOut = false;
  bool _isDeletingPhoto = false;

  Future<void> _signOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await _authRepository.signOut();
      if (mounted) context.go('/login');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  Future<void> _changePhoto(String? photoUrl) async {
    final updatedUrl = await showDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      barrierDismissible: false,
      builder: (context) => ChangePhotoDialog(photoUrl: photoUrl),
    );

    // Якщо користувач зберіг нове фото, примусово оновлюємо екран
    if (updatedUrl != null && mounted) {
      setState(() {});
    }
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

    setState(() => _isDeletingPhoto = true);
    try {
      await _authRepository.updatePhotoUrl(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Фото видалено')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isDeletingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _userChanges,
      initialData: _authRepository.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.connectionState == ConnectionState.waiting
            ? snapshot.data ?? _authRepository.currentUser
            : snapshot.data;
        final display = UserDisplay.fromUser(user);
        return PageBody(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 900;
              final profile = _ProfileCard(
                display: display,
                onChangePhoto: () => _changePhoto(display.photoUrl),
                onDeletePhoto: () => _deletePhoto(display),
                isDeletingPhoto: _isDeletingPhoto,
              );
              final details = _ProfileDetails(
                key: ValueKey(user?.uid),
                display: display,
                onSignOut: _signOut,
                isSigningOut: _isSigningOut,
              );
              return narrow
                  ? Column(
                      children: [profile, const SizedBox(height: 20), details],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 280, child: profile),
                        const SizedBox(width: 24),
                        Expanded(child: details),
                      ],
                    );
            },
          ),
        );
      },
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
                  radius: 52,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 36,
                    height: 36,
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
    super.key,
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
  final _authRepository = AuthRepository();
  bool _isSaving = false;
  late String _syncedFirstName;
  late String _syncedLastName;

  @override
  void initState() {
    super.initState();
    _syncAllFields(widget.display);
  }

  @override
  void didUpdateWidget(covariant _ProfileDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    final formIsPristine =
        _firstNameController.text == _syncedFirstName &&
        _lastNameController.text == _syncedLastName;
    if (formIsPristine &&
        (oldWidget.display.firstName != widget.display.firstName ||
            oldWidget.display.lastName != widget.display.lastName)) {
      _setText(_firstNameController, widget.display.firstName);
      _setText(_lastNameController, widget.display.lastName);
      _syncedFirstName = widget.display.firstName;
      _syncedLastName = widget.display.lastName;
    }
    _setText(_emailController, widget.display.email);
  }

  void _syncAllFields(UserDisplay display) {
    _firstNameController.text = display.firstName;
    _lastNameController.text = display.lastName;
    _emailController.text = display.email;
    _syncedFirstName = display.firstName;
    _syncedLastName = display.lastName;
  }

  void _setText(TextEditingController controller, String value) {
    if (controller.text != value) controller.text = value;
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await _authRepository.updateDisplayName(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
      );
      if (!mounted) return;
      _syncedFirstName = _firstNameController.text;
      _syncedLastName = _lastNameController.text;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Зміни збережено')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(authErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Особисті дані',
          child: Form(
            key: _formKey,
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
                      enabled: !_isSaving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? "Введіть ім'я"
                          : null,
                    );
                    final lastName = AppTextField(
                      label: 'Прізвище',
                      controller: _lastNameController,
                      enabled: !_isSaving,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Введіть прізвище'
                          : null,
                    );
                    final email = AppTextField(
                      label: 'Email',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      readOnly: true,
                      suffixIcon: const Icon(
                        Icons.lock_outline,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    );
                    final phone = AppTextField(
                      label: 'Телефон',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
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
                      isLoading: _isSaving,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Безпека',
          child: Row(
            children: [
              const Icon(Icons.lock_outline, color: AppColors.primary),
              const SizedBox(width: 12),
              const Expanded(child: Text('Пароль облікового запису')),
              OutlinedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierColor: Colors.black54,
                  barrierDismissible: false,
                  builder: (context) => const ChangePasswordDialog(),
                ),
                child: const Text('Змінити пароль'),
              ),
            ],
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
        const SizedBox(height: 4),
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
                : const Icon(Icons.logout),
            label: const Text(
              'Вийти з облікового запису',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

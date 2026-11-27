import 'package:flutter/material.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    super.key,
    this.isPassword = false,
    this.obscureText = false,
    this.showVisibilityToggle = true,
    this.helperText,
    this.helperStyle,
    this.hintText,
    this.initialValue,
    this.keyboardType,
    this.controller,
    this.validator,
    this.enabled = true,
    this.readOnly = false,
    this.suffixIcon,
    this.onChanged,
    this.autovalidateMode,
    this.minLines,
    this.errorMaxLines,
    this.onTap,
    this.maxLines = 1,
  });

  final String label;
  final bool isPassword;
  final bool obscureText;
  final bool showVisibilityToggle;
  final String? helperText;
  final TextStyle? helperStyle;
  final String? hintText;
  final String? initialValue;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final bool readOnly;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final AutovalidateMode? autovalidateMode;
  final int? minLines;
  final int? errorMaxLines;
  final GestureTapCallback? onTap;
  final int? maxLines;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      obscureText: widget.obscureText || (widget.isPassword && _obscureText),
      keyboardType: widget.keyboardType,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      onChanged: widget.onChanged,
      onTap: widget.onTap,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      autovalidateMode: widget.autovalidateMode,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText,
        helperText: widget.helperText,
        helperStyle: widget.helperStyle,
        errorMaxLines: widget.errorMaxLines ?? 2,
        suffixIcon: widget.isPassword && widget.showVisibilityToggle
            ? IconButton(
                tooltip: _obscureText ? 'Показати пароль' : 'Сховати пароль',
                onPressed: widget.enabled
                    ? () => setState(() => _obscureText = !_obscureText)
                    : null,
                icon: Icon(
                  _obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : widget.suffixIcon,
      ),
    );
  }
}

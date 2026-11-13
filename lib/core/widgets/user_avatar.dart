import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.initials,
    super.key,
    this.photoUrl,
    this.radius = 22,
  });

  final String initials;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    if (url == null || url.isEmpty) return _initialsAvatar();

    return ClipOval(
      child: Image.network(
        url,
        key: ValueKey(photoUrl),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            width: radius * 2,
            height: radius * 2,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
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
        errorBuilder: (context, error, stackTrace) => _initialsAvatar(),
      ),
    );
  }

  Widget _initialsAvatar() {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryContainer,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius >= 40 ? 32 : 14,
          color: radius >= 40 ? const Color(0xFF3B0A00) : AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

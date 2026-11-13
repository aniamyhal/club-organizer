import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';

class ClubOrganizerApp extends StatelessWidget {
  const ClubOrganizerApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Органайзер навчального гуртка',
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
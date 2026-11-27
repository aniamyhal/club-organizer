import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/materials/providers/materials_provider.dart';
import 'features/members/providers/members_provider.dart';
import 'features/profile/providers/profile_provider.dart';
import 'features/schedule/providers/meetings_provider.dart';
import 'features/tasks/providers/tasks_provider.dart';

class ClubOrganizerApp extends StatelessWidget {
  const ClubOrganizerApp({required this.router, this.authProvider, super.key});

  final GoRouter router;
  final AuthProvider? authProvider;

  @override
  Widget build(BuildContext context) {
    final externalAuth = authProvider;

    return MultiProvider(
      providers: [
        if (externalAuth != null)
          ChangeNotifierProvider<AuthProvider>.value(value: externalAuth)
        else
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<ProfileProvider>(
          create: (context) => ProfileProvider(context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => MeetingsProvider()),
        ChangeNotifierProvider(create: (_) => MembersProvider()),
        ChangeNotifierProvider(create: (_) => TasksProvider()),
        ChangeNotifierProvider(create: (_) => MaterialsProvider()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Органайзер навчального гуртка',
        locale: const Locale('uk'),
        supportedLocales: const [Locale('uk')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }
}

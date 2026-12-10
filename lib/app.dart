import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/storage/storage_repository.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/materials/data/materials_repository.dart';
import 'features/materials/providers/materials_provider.dart';
import 'features/members/data/members_repository.dart';
import 'features/members/providers/members_provider.dart';
import 'features/profile/data/profile_repository.dart';
import 'features/profile/providers/profile_provider.dart';
import 'features/schedule/data/meetings_repository.dart';
import 'features/schedule/providers/meetings_provider.dart';
import 'features/tasks/data/tasks_repository.dart';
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
        Provider<StorageRepository>(create: (_) => SupabaseStorageRepository()),
        Provider<ProfileRepository>(create: (_) => ProfileRepository()),
        ChangeNotifierProvider<ProfileProvider>(
          create: (context) => ProfileProvider(
            context.read<AuthProvider>(),
            repository: context.read<ProfileRepository>(),
            storage: context.read<StorageRepository>(),
          ),
        ),
        Provider<MeetingsRepository>(
          create: (_) => FirestoreMeetingsRepository(),
        ),
        Provider<MembersRepository>(
          create: (_) => FirestoreMembersRepository(),
        ),
        Provider<TasksRepository>(create: (_) => FirestoreTasksRepository()),
        Provider<MaterialsRepository>(
          create: (_) => FirestoreMaterialsRepository(),
        ),
        ChangeNotifierProvider<MeetingsProvider>(
          create: (context) => MeetingsProvider(
            repository: context.read<MeetingsRepository>(),
            auth: context.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<MembersProvider>(
          create: (context) => MembersProvider(
            repository: context.read<MembersRepository>(),
            auth: context.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<TasksProvider>(
          create: (context) => TasksProvider(
            repository: context.read<TasksRepository>(),
            auth: context.read<AuthProvider>(),
          ),
        ),
        ChangeNotifierProvider<MaterialsProvider>(
          create: (context) => MaterialsProvider(
            repository: context.read<MaterialsRepository>(),
            storage: context.read<StorageRepository>(),
            auth: context.read<AuthProvider>(),
          ),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: AppConfig.appName,
        builder: (context, child) {
          if (AppConfig.isDev) {
            return Banner(
              message: 'DEV',
              location: BannerLocation.topEnd,
              child: child!,
            );
          }
          return child!;
        },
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

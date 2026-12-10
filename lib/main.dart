import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/supabase_config.dart';
import 'core/router/app_router.dart';
import 'features/auth/providers/auth_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = 'https://60b4537c4de2e36bca2a4154f80fddee@o4512385199505408.ingest.de.sentry.io/4512385209860176';
    },
    appRunner: () async {
      WidgetsFlutterBinding.ensureInitialized();
      if (AppConfig.enableLogging) {
        debugPrint('Starting app in ${AppConfig.env} mode');
      }
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );

      final authProvider = AuthProvider();
      await authProvider.initialize();

      final router = createAppRouter(
        isLoggedIn: () => authProvider.isAuthenticated,
        refreshListenable: authProvider,
      );
      runApp(ClubOrganizerApp(router: router, authProvider: authProvider));
    },
  );
}

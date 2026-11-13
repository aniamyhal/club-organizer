import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'core/router/auth_refresh_notifier.dart';
import 'firebase_options.dart';

Future<void> main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = 'https://60b4537c4de2e36bca2a4154f80fddee@o4512385199505408.ingest.de.sentry.io/4512385209860176';
    },
    appRunner: () async {
      WidgetsFlutterBinding.ensureInitialized();
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await FirebaseAuth.instance.authStateChanges().first;

      final router = createAppRouter(
        isLoggedIn: () => FirebaseAuth.instance.currentUser != null,
        refreshListenable: AuthRefreshNotifier(
          FirebaseAuth.instance.authStateChanges(),
        ),
        observers: [
          FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
        ],
      );
      runApp(ClubOrganizerApp(router: router));
    },
  );
}

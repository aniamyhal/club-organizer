class AppConfig {
  const AppConfig._();

  static const String env = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Органайзер (DEV)',
  );
  static const bool enableLogging = bool.fromEnvironment(
    'ENABLE_LOGGING',
    defaultValue: true,
  );

  static bool get isDev => env == 'development';
}

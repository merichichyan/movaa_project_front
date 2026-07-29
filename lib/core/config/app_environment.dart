import 'env_config.dart';

class AppEnvironment {
  static late EnvConfig _config;

  static void init({EnvConfig? config}) {
    _config = config ?? EnvConfig.fromEnvironment();
  }

  static EnvConfig get config => _config;

  static AppEnvironmentType get environmentType => _config.environmentType;
  static String get appName => _config.appName;
  static String get apiBaseUrl => _config.apiBaseUrl;
  static String get oneSignalAppId => _config.oneSignalAppId;

  static bool get isDev => _config.isDev;
  static bool get isStaging => _config.isStaging;
  static bool get isProd => _config.isProd;
}

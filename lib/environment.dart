import 'core/config/app_environment.dart';
import 'core/config/env_config.dart';

class Environment {
  static const String dev = 'dev';
  static const String prod = 'prod';

  static String get current => AppEnvironment.isDev ? dev : prod;
  static bool get isDev => AppEnvironment.isDev;
  static bool get isProd => AppEnvironment.isProd;

  static String get oneSignalAppId => AppEnvironment.oneSignalAppId;
  static String get apiBaseUrl => AppEnvironment.apiBaseUrl;

  static EnvConfig get config => AppEnvironment.config;
}

import 'dart:io';
import 'package:flutter/foundation.dart';

enum AppEnvironmentType { dev, staging, prod }

class EnvConfig {
  final AppEnvironmentType environmentType;
  final String appName;
  final String apiBaseUrl;
  final String oneSignalAppId;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final bool enableHttpLogging;

  const EnvConfig({
    required this.environmentType,
    required this.appName,
    required this.apiBaseUrl,
    required this.oneSignalAppId,
    this.connectTimeout = const Duration(seconds: 60),
    this.receiveTimeout = const Duration(seconds: 60),
    this.enableHttpLogging = true,
  });

  bool get isDev => environmentType == AppEnvironmentType.dev;
  bool get isStaging => environmentType == AppEnvironmentType.staging;
  bool get isProd => environmentType == AppEnvironmentType.prod;

  static String get defaultDevBaseUrl {
    const useLocal = bool.fromEnvironment('USE_LOCAL_API', defaultValue: false);
    if (useLocal) {
      if (kIsWeb) {
        return 'http://localhost:5034/api';
      }
      if (!kIsWeb && Platform.isAndroid) {
        return 'http://10.0.2.2:5034/api';
      }
      return 'http://localhost:5034/api';
    }
    return 'https://movaa-project-back.onrender.com/api';
  }

  static const String defaultProdBaseUrl = 'https://movaa-project-back.onrender.com/api';

  factory EnvConfig.fromEnvironment() {
    const envStr = String.fromEnvironment('ENVIRONMENT', defaultValue: '');
    const configuredUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');
    const oneSignalId = String.fromEnvironment(
      'ONESIGNAL_APP_ID',
      defaultValue: 'YOUR_ONESIGNAL_APP_ID',
    );

    AppEnvironmentType type;
    switch (envStr.toLowerCase()) {
      case 'dev':
      case 'development':
        type = AppEnvironmentType.dev;
        break;
      case 'staging':
        type = AppEnvironmentType.staging;
        break;
      case 'prod':
      case 'production':
      default:
        type = AppEnvironmentType.prod;
        break;
    }

    final baseUrl = configuredUrl.isNotEmpty
        ? configuredUrl
        : (type == AppEnvironmentType.dev ? defaultDevBaseUrl : defaultProdBaseUrl);

    return EnvConfig(
      environmentType: type,
      appName: type == AppEnvironmentType.dev ? 'Movaa (Dev)' : 'Movaa',
      apiBaseUrl: baseUrl,
      oneSignalAppId: oneSignalId,
      enableHttpLogging: type != AppEnvironmentType.prod,
    );
  }
}

import 'package:flutter/material.dart';
import 'app.dart';
import 'core/config/app_environment.dart';
import 'core/di/injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize App Environment
  AppEnvironment.init();

  // Initialize Dependency Injection
  await di.initDependencies();

  runApp(const MovaaApp());
}

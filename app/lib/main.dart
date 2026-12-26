import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/errors/observability.dart';
import 'core/theme/appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Observability.installGlobalHandlers();

  final config = AppConfig.fromEnvironment();
  if (config.usesRemoteBackend) {
    try {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
      );
    } on Exception catch (error, stack) {
      Observability.recordError(error, stack, context: 'Supabase.initialize');
    }
  }

  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } on Exception {
    debugPrint('Inbly usará la apariencia del dispositivo.');
  }

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        preferencesProvider.overrideWithValue(preferences),
      ],
      child: const InblyApp(),
    ),
  );
}

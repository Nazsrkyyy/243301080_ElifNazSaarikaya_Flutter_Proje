import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/bootstrap/app_bootstrap.dart';
import 'app/bootstrap/app_env.dart';
import 'app/smart_elevator_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr');
  await loadAppEnvironment();
  await hydrateOpenAiKeyFromPrefs();
  ensureSqfliteForDesktop();
  try {
    await bootstrapSupabase();
  } catch (e, st) {
    debugPrint('bootstrapSupabase: $e\n$st');
  }
  try {
    await bootstrapLocalData();
  } catch (e, st) {
    debugPrint('bootstrapLocalData: $e\n$st');
  }
  runApp(const ProviderScope(child: SmartElevatorApp()));
}

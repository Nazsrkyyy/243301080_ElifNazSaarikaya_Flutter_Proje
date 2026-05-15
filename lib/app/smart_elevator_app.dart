import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/application/sync_engine_notifier.dart';
import '../features/maintenance_schedule/application/maintenance_schedule_providers.dart';
import '../features/technician_panel/application/technician_panel_providers.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';

class SmartElevatorApp extends ConsumerStatefulWidget {
  const SmartElevatorApp({super.key});

  @override
  ConsumerState<SmartElevatorApp> createState() => _SmartElevatorAppState();
}

class _SmartElevatorAppState extends ConsumerState<SmartElevatorApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncEngineProvider.notifier).flushQueue();
      ref.invalidate(myActiveWorkOrdersProvider);
      ref.invalidate(periodicDueElevatorsProvider);
      ref.invalidate(recentMaintenanceReportsProvider);
      ref.invalidate(sahaElevatorsProvider);
      ref.invalidate(sahaWorkOrdersProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(appThemeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Akıllı Asansör Bakım',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      routerConfig: router,
    );
  }
}

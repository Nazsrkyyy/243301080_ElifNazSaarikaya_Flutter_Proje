import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ar_guidance/presentation/ar_guidance_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/dashboard/presentation/predictive_dashboard_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/maintenance/presentation/maintenance_form_page.dart';
import '../../features/maintenance_schedule/presentation/maintenance_schedule_page.dart';
import '../../features/nfc/presentation/nfc_reader_page.dart';
import '../../features/technician_panel/presentation/technician_panel_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import 'app_shell_page.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: HomePage.routePath,
    routes: [
      GoRoute(
        path: LoginPage.routePath,
        name: LoginPage.routeName,
        builder: (context, state) => const LoginPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShellPage(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: HomePage.routePath,
                name: HomePage.routeName,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: PredictiveDashboardPage.routePath,
                name: PredictiveDashboardPage.routeName,
                builder: (context, state) => const PredictiveDashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: MaintenanceSchedulePage.routePath,
                name: MaintenanceSchedulePage.routeName,
                builder: (context, state) => const MaintenanceSchedulePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: MaintenanceFormPage.routePath,
                name: MaintenanceFormPage.routeName,
                builder: (context, state) => MaintenanceFormPage(
                  prefillElevatorId: state.uri.queryParameters['elevator_id'],
                  prefillWorkOrderId: state.uri.queryParameters['work_order_id'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: TechnicianPanelPage.routePath,
                name: TechnicianPanelPage.routeName,
                builder: (context, state) => const TechnicianPanelPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: SettingsPage.routePath,
        name: SettingsPage.routeName,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: ArGuidancePage.routePath,
        name: ArGuidancePage.routeName,
        builder: (context, state) => const ArGuidancePage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: NfcReaderPage.routePath,
        name: NfcReaderPage.routeName,
        builder: (context, state) => const NfcReaderPage(),
      ),
    ],
  );
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/technician_panel/presentation/technician_panel_page.dart';
import '../../features/ar_guidance/presentation/ar_guidance_page.dart';
import '../../features/maintenance_schedule/presentation/maintenance_schedule_page.dart';
import '../../features/nfc/presentation/nfc_reader_page.dart';
import '../../features/settings/presentation/settings_page.dart';

class AppShellPage extends ConsumerWidget {
  const AppShellPage({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  String _title(int index) {
    return switch (index) {
      0 => 'Kontrol paneli',
      1 => 'Kestirimci bakım',
      2 => 'Bakım takibi',
      3 => 'Bakım formu',
      4 => 'Saha paneli',
      _ => 'Akıllı bakım',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final name = profile.valueOrNull?['full_name'] as String? ?? 'Kullanıcı';
    final role = profile.valueOrNull?['role'] as String? ?? '';

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.secondary,
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (role.isNotEmpty)
                        Text(
                          role,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white70,
                              ),
                        ),
                    ],
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.event_note_outlined),
                title: const Text('Bakım takibi'),
                subtitle: const Text('İş emirleri ve periyodik süreler'),
                onTap: () {
                  Navigator.pop(context);
                  context.go(MaintenanceSchedulePage.routePath);
                },
              ),
              ListTile(
                leading: const Icon(Icons.engineering_outlined),
                title: const Text('Saha paneli'),
                subtitle: const Text('Seri no, talimat, iş emri'),
                onTap: () {
                  Navigator.pop(context);
                  context.go(TechnicianPanelPage.routePath);
                },
              ),
              ListTile(
                leading: const Icon(Icons.view_in_ar_outlined),
                title: const Text('AR onarım kılavuzu'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(ArGuidancePage.routePath);
                },
              ),
              ListTile(
                leading: const Icon(Icons.nfc_rounded),
                title: const Text('NFC ile asansör oku'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(NfcReaderPage.routePath);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Ayarlar'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(SettingsPage.routePath);
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.login),
                title: const Text('Giriş (isteğe bağlı)'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(LoginPage.routePath);
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Oturumu kapat'),
                onTap: () async {
                  await Supabase.instance.client.auth.signOut();
                  ref.invalidate(authSessionProvider);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Text(_title(navigationShell.currentIndex)),
      ),
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: navigationShell.goBranch,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.warning_amber_outlined),
            selectedIcon: Icon(Icons.warning_amber),
            label: 'AI uyarı',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Takip',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Form',
          ),
          NavigationDestination(
            icon: Icon(Icons.engineering_outlined),
            selectedIcon: Icon(Icons.engineering),
            label: 'Saha',
          ),
        ],
      ),
    );
  }
}

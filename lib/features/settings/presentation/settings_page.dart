import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../app/bootstrap/app_env.dart';
import '../../../app/theme/theme_mode_controller.dart';
import '../../../core/data/supabase_auth_bootstrap.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  static const routePath = '/settings';
  static const routeName = 'settings';

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _openAiCtrl = TextEditingController();
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    final key = envOpenAiApiKey();
    if (key.isNotEmpty) {
      _openAiCtrl.text = key;
    }
  }

  @override
  void dispose() {
    _openAiCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveOpenAiKey() async {
    final key = _openAiCtrl.text.trim();
    if (key.isEmpty) return;
    await persistOpenAiKey(key);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OpenAI anahtarı kaydedildi')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(appThemeModeProvider);
    final notifier = ref.read(appThemeModeProvider.notifier);
    final hasSession = currentTechnicianId() != null;
    final hasTechEnv = envSahaTechEmail().isNotEmpty || envSahaTechnicianId().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('Sistem'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Aydınlık'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Karanlık'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (s) => notifier.setMode(s.first),
          ),
          const SizedBox(height: 24),
          _StatusRow(label: 'Supabase', ok: isSupabaseConfigured),
          _StatusRow(label: 'OpenAI', ok: isOpenAiConfigured),
          _StatusRow(label: 'Teknisyen oturumu', ok: hasSession || hasTechEnv),
          const SizedBox(height: 12),
          Text(
            'Supabase SQL Editor’da şu dosyaları sırayla çalıştırın: '
            '20260514000000_maintenance_tracking.sql ve '
            '20260515000000_saha_field_rls.sql. '
            'Bakım raporu için kök .env dosyasına SAHA_TECH_EMAIL ve '
            'SAHA_TECH_PASSWORD (veya SAHA_TECHNICIAN_ID) ekleyin.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _openAiCtrl,
            obscureText: _obscureKey,
            decoration: InputDecoration(
              labelText: 'OpenAI API anahtarı',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(_obscureKey ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _saveOpenAiKey,
            child: const Text('Anahtarı kaydet'),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Icon(
        ok ? Icons.check_circle : Icons.cancel_outlined,
        color: ok ? Colors.green : Colors.orange,
      ),
    );
  }
}

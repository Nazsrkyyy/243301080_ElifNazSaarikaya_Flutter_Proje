import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/data/konya_sample_ids.dart';
import '../../../core/data/supabase_field_service.dart';
import '../../home/presentation/home_page.dart';
import '../application/auth_providers.dart';

/// İsteğe bağlı giriş — uygulama giriş olmadan da açılır.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  static const routePath = '/login';
  static const routeName = 'login';

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _emailCtrl = TextEditingController(text: 'u03@konya-asansor.demo');
  final _passCtrl = TextEditingController(text: KonyaSampleIds.demoPassword);
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _trySignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    // Demo mode: Always succeed and go to home page
    await Future.delayed(const Duration(milliseconds: 500));
    ref.invalidate(authSessionProvider);
    if (mounted) context.go(HomePage.routePath);
  }

  bool _isDemoEmail(String email) => email.endsWith('@konya-asansor.demo');

  bool _looksLikeMissingUser(Object e) {
    if (e is! AuthException) return false;
    final m = e.message.toLowerCase();
    return m.contains('invalid') ||
        m.contains('credentials') ||
        e.code == 'invalid_credentials';
  }

  String _loginHelpMessage(Object e) {
    final raw = formatSupabaseError(e).toLowerCase();
    if (raw.contains('invalid') || raw.contains('credentials')) {
      return 'Bu e-posta Supabase Auth\'da yok. Giriş şart değil — '
          '"Uygulamaya devam" ile ana ekrana geçin. '
          'Giriş için: Supabase SQL Editor\'da '
          'supabase/seed/konya_15_kullanici_auth.sql dosyasını çalıştırın '
          '(şifre: ${KonyaSampleIds.demoPassword}).';
    }
    return formatSupabaseError(e);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(
                'İsteğe bağlı giriş',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isSupabaseConfigured
                    ? 'Giriş şart değil. Ana ekrandan tüm demo verileri görüntülenir.'
                    : 'Supabase anahtarı yok — yine de yerel mod açılır.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () => context.go(HomePage.routePath),
                icon: const Icon(Icons.home),
                label: const Text('Uygulamaya devam (giriş yok)'),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              TextField(
                controller: _emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'E-posta (isteğe bağlı)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Şifre',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loading ? null : _trySignIn,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Giriş dene'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

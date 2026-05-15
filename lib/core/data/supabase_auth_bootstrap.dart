import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/bootstrap/app_bootstrap.dart';
import '../../app/bootstrap/app_env.dart';

/// Oturum yoksa .env teknisyen hesabı veya (isteğe bağlı) anonim giriş dener.
Future<void> ensureTechnicianSession() async {
  if (!isSupabaseConfigured) return;
  final client = Supabase.instance.client;
  if (client.auth.currentSession != null) return;

  final email = envSahaTechEmail();
  final password = envSahaTechPassword();
  if (email.isNotEmpty && password.isNotEmpty) {
    try {
      await client.auth.signInWithPassword(email: email, password: password);
      return;
    } catch (e) {
      debugPrint('SAHA_TECH e-posta girişi başarısız: $e');
    }
  }

  try {
    await client.auth.signInAnonymously();
  } catch (e) {
    debugPrint(
      'Anonim giriş kapalı (normal). Saha RLS migration + anon key yeterli: $e',
    );
  }
}

String? currentTechnicianId() =>
    isSupabaseConfigured ? Supabase.instance.client.auth.currentUser?.id : null;

/// Bakım raporu için teknisyen UUID: oturum → .env `SAHA_TECHNICIAN_ID`.
String? resolveTechnicianId() {
  final session = currentTechnicianId();
  if (session != null && session.isNotEmpty) return session;
  final fromEnv = envSahaTechnicianId();
  return fromEnv.isEmpty ? null : fromEnv;
}

bool get hasTechnicianIdentity => resolveTechnicianId() != null;

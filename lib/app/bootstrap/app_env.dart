import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../core/ai/openai_key_store.dart';
import 'root_env_merge_stub.dart'
    if (dart.library.io) 'root_env_merge_io.dart' as root_merge;

/// Önce `assets/env/.env`, varsa kök `.env` ile üzerine yazar; OpenAI cihaz prefs.
/// `--dart-define=...` her zaman en yüksek önceliklidir.
Future<void> loadAppEnvironment() async {
  await dotenv.load(fileName: 'assets/env/.env', isOptional: true);
  root_merge.mergeProjectRootEnv();
  await OpenAiKeyStore.syncFromDotenvIfPresent();
}

String envSupabaseUrl() {
  const fromDefine = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.env['SUPABASE_URL']?.trim() ?? '';
}

String envSupabaseAnonKey() {
  const fromDefine =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
}

bool get isSupabaseConfiguredEnv =>
    envSupabaseUrl().isNotEmpty && envSupabaseAnonKey().isNotEmpty;

/// OpenAI (risk asistanı). Öncelik: dart-define → .env → cihaz prefs.
String envOpenAiApiKey() {
  const fromDefine =
      String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  final fromDotenv = dotenv.env['OPENAI_API_KEY']?.trim();
  if (fromDotenv != null && fromDotenv.isNotEmpty) return fromDotenv;
  return _cachedPrefsOpenAiKey ?? '';
}

String? _cachedPrefsOpenAiKey;

/// `main` içinde await ile çağrılır; prefs anahtarını belleğe alır.
Future<void> hydrateOpenAiKeyFromPrefs() async {
  _cachedPrefsOpenAiKey = await OpenAiKeyStore.read();
}

Future<void> persistOpenAiKey(String key) async {
  await OpenAiKeyStore.save(key);
  _cachedPrefsOpenAiKey = key.trim();
  dotenv.env['OPENAI_API_KEY'] = key.trim();
}

bool get isOpenAiConfigured => envOpenAiApiKey().isNotEmpty;

/// Saha teknisyeni e-posta/şifre (Supabase Auth → kullanıcı oluşturun).
String envSahaTechEmail() {
  const fromDefine =
      String.fromEnvironment('SAHA_TECH_EMAIL', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.env['SAHA_TECH_EMAIL']?.trim() ?? '';
}

String envSahaTechPassword() {
  const fromDefine =
      String.fromEnvironment('SAHA_TECH_PASSWORD', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.env['SAHA_TECH_PASSWORD']?.trim() ?? '';
}

/// Bakım raporu FK: `public.users` içinde kayıtlı teknisyen UUID.
String envSahaTechnicianId() {
  const fromDefine =
      String.fromEnvironment('SAHA_TECHNICIAN_ID', defaultValue: '');
  if (fromDefine.isNotEmpty) return fromDefine;
  return dotenv.env['SAHA_TECHNICIAN_ID']?.trim() ?? '';
}

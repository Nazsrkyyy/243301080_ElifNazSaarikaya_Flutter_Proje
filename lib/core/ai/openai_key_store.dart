import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cihazda saklanan OpenAI anahtarı (APK’da kök `.env` olmadığı için).
final class OpenAiKeyStore {
  OpenAiKeyStore._();

  static const _prefsKey = 'openai_api_key';
  static SharedPreferences? _prefs;

  static Future<void> ensureReady() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Future<String?> read() async {
    await ensureReady();
    final v = _prefs!.getString(_prefsKey)?.trim();
    if (v == null || v.isEmpty) return null;
    return v;
  }

  static Future<void> save(String key) async {
    await ensureReady();
    await _prefs!.setString(_prefsKey, key.trim());
  }

  static Future<void> clear() async {
    await ensureReady();
    await _prefs!.remove(_prefsKey);
  }

  /// Masaüstü / `flutter run` sırasında `.env`’den okunan anahtarı cihaza kopyalar.
  static Future<void> syncFromDotenvIfPresent() async {
    final fromEnv = dotenv.env['OPENAI_API_KEY']?.trim();
    if (fromEnv == null || fromEnv.isEmpty) return;
    final existing = await read();
    if (existing != null && existing.isNotEmpty) return;
    await save(fromEnv);
  }
}

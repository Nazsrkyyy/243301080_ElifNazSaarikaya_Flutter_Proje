import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../app/bootstrap/app_env.dart';

/// OpenAI Chat Completions ile risk özeti (metin + isteğe bağlı görüntü).
final class OpenAiRiskService {
  OpenAiRiskService({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;
  static final Uri _endpoint = Uri.parse('https://api.openai.com/v1/chat/completions');

  Future<String> analyzeElevatorRisk({
    required String technicianQuestion,
    Uint8List? imageBytes,
    String imageMimeType = 'image/jpeg',
  }) async {
    final key = envOpenAiApiKey();
    if (key.isEmpty) {
      throw StateError(
        'OPENAI_API_KEY yok. Kök .env veya Ayarlar → OpenAI API anahtarı.',
      );
    }

    const system =
        'Sen deneyimli bir asansör bakım teknisyeni danışmanısın. Çelik halat, '
        'kompenasyon, fren, kapı ve güvenlik sistemlerine odaklan. Türkçe, net ve '
        'uygulanabilir öneriler ver. Resmi muayene yerine geçmezsin.';

    final question = technicianQuestion.trim().isEmpty
        ? 'Halat ve süspansiyon risk değerlendirmesi yap.'
        : technicianQuestion.trim();

    final List<Map<String, dynamic>> messages = [
      {'role': 'system', 'content': system},
    ];

    if (imageBytes != null && imageBytes.isNotEmpty) {
      messages.add({
        'role': 'user',
        'content': [
          {'type': 'text', 'text': question},
          {
            'type': 'image_url',
            'image_url': {
              'url': 'data:$imageMimeType;base64,${base64Encode(imageBytes)}',
            },
          },
        ],
      });
    } else {
      messages.add({'role': 'user', 'content': question});
    }

    final res = await _http
        .post(
          _endpoint,
          headers: {
            'Authorization': 'Bearer $key',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': 'gpt-4o-mini',
            'temperature': 0.25,
            'max_tokens': 1200,
            'messages': messages,
          }),
        )
        .timeout(const Duration(seconds: 90));

    if (res.statusCode != 200) {
      final err = _parseApiError(res.body);
      throw Exception('OpenAI ${res.statusCode}: $err');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('OpenAI boş yanıt');
    }
    final message = (choices.first as Map<String, dynamic>)['message'] as Map<String, dynamic>?;
    final content = message?['content'];
    if (content is String && content.trim().isNotEmpty) {
      return content.trim();
    }
    throw Exception('OpenAI yanıtı okunamadı');
  }

  String _parseApiError(String body) {
    try {
      final m = jsonDecode(body) as Map<String, dynamic>;
      final err = m['error'];
      if (err is Map) {
        return '${err['message'] ?? err['type'] ?? body}';
      }
    } catch (_) {}
    return body.length > 200 ? '${body.substring(0, 200)}…' : body;
  }

  void close() {
    _http.close();
  }
}

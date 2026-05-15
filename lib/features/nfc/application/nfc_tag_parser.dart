import 'package:nfc_manager/nfc_manager.dart';

/// Platformdan gelen `NfcTag.data` haritasından okunabilir bir kimlik üretir.
/// Önce `nfca` / `nfcb` / `nfcf` / `nfcv` `identifier` baytları (hex),
/// yoksa `ndef` önbellek metni (UTF-8) denenir.
final class NfcTagParser {
  NfcTagParser._();

  static String? fingerprint(NfcTag tag) {
    // ignore: invalid_use_of_protected_member — platform ham etiket haritası.
    final data = tag.data;
    if (data is! Map) return null;
    final map = Map<Object?, Object?>.from(data);

    for (final key in const ['nfca', 'nfcb', 'nfcf', 'nfcv']) {
      final tech = map[key];
      if (tech is Map && tech['identifier'] != null) {
        final raw = tech['identifier'];
        if (raw is! List) continue;
        final bytes = raw.map((e) => (e as num).toInt()).toList();
        if (bytes.isEmpty) continue;
        return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
      }
    }

    final ndef = map['ndef'];
    if (ndef is Map) {
      final cached = ndef['cachedNdefMessage'];
      if (cached is Map && cached['records'] is List) {
        for (final rec in cached['records'] as List) {
          if (rec is! Map) continue;
          final tnf = rec['typeNameFormat'];
          final payload = rec['payload'];
          if (payload is List && payload.isNotEmpty) {
            final bytes = payload.map((e) => (e as num).toInt()).toList();
            if (tnf == 0x01) {
              final langLen = bytes.isNotEmpty ? bytes[0] & 0x3f : 0;
              final textBytes = bytes.length > 1 + langLen
                  ? bytes.sublist(1 + langLen)
                  : <int>[];
              if (textBytes.isNotEmpty) {
                try {
                  final s = String.fromCharCodes(textBytes).trim();
                  if (s.isNotEmpty) return s;
                } catch (_) {}
              }
            }
          }
        }
      }
    }

    return null;
  }
}

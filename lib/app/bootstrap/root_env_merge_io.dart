import 'dart:io' show Directory, File, Platform;

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Proje kökündeki `.env` dosyasını okur (yalnızca io).
void mergeProjectRootEnv() {
  for (final path in _envCandidates()) {
    try {
      final f = File(path);
      if (!f.existsSync()) continue;
      _mergeEnvFile(f);
      return;
    } catch (_) {}
  }
}

Iterable<String> _envCandidates() sync* {
  yield '.env';
  try {
    var dir = Directory.current;
    for (var i = 0; i < 6; i++) {
      yield '${dir.path}${Platform.pathSeparator}.env';
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
  } catch (_) {}
}

void _mergeEnvFile(File f) {
  try {
    final content = f.readAsStringSync();
    for (final line in content.split('\n')) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      final i = t.indexOf('=');
      if (i <= 0) continue;
      final key = t.substring(0, i).trim();
      var val = t.substring(i + 1).trim();
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        val = val.substring(1, val.length - 1);
      }
      if (key.isNotEmpty && val.isNotEmpty) {
        dotenv.env[key] = val;
      }
    }
  } catch (_) {}
}

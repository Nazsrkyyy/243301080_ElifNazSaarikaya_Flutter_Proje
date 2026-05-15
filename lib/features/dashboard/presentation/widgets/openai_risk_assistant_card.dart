import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/bootstrap/app_env.dart';
import '../../../../core/ai/openai_risk_service.dart';

class OpenAiRiskAssistantCard extends StatefulWidget {
  const OpenAiRiskAssistantCard({super.key});

  @override
  State<OpenAiRiskAssistantCard> createState() => _OpenAiRiskAssistantCardState();
}

class _OpenAiRiskAssistantCardState extends State<OpenAiRiskAssistantCard> {
  final _questionCtrl = TextEditingController(
    text: 'Halat ve süspansiyon açısından risk değerlendirmesi yap.',
  );
  String? _result;
  String? _error;
  bool _loading = false;
  Uint8List? _imageBytes;
  String _imageMime = 'image/jpeg';

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 82,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final path = x.path.toLowerCase();
    setState(() {
      _imageBytes = bytes;
      _imageMime = path.endsWith('.png') ? 'image/png' : 'image/jpeg';
      _error = null;
    });
  }

  Future<void> _runAnalysis() async {
    if (!isOpenAiConfigured) {
      setState(() => _error = 'OpenAI kapalı — Ayarlar’dan anahtarı kaydedin.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    final svc = OpenAiRiskService();
    try {
      final text = await svc.analyzeElevatorRisk(
        technicianQuestion: _questionCtrl.text,
        imageBytes: _imageBytes,
        imageMimeType: _imageMime,
      );
      if (mounted) {
        setState(() {
          _result = text;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    } finally {
      svc.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ready = isOpenAiConfigured;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('AI risk', style: TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                Icon(
                  ready ? Icons.check_circle : Icons.warning_amber_rounded,
                  color: ready ? Colors.green : scheme.error,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _QuickChip(
                  label: 'Halat',
                  onTap: () => _questionCtrl.text =
                      'Çelik halatlarda aşınma ve kopma riskini değerlendir.',
                ),
                _QuickChip(
                  label: 'Fren',
                  onTap: () => _questionCtrl.text =
                      'Fren sistemi güvenlik risklerini listele.',
                ),
                _QuickChip(
                  label: 'Kapı',
                  onTap: () => _questionCtrl.text =
                      'Kabin kapısı ve kilit emniyet risklerini değerlendir.',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _questionCtrl,
              minLines: 2,
              maxLines: 5,
              enabled: ready && !_loading,
              decoration: const InputDecoration(
                labelText: 'Soru',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            if (!kIsWeb)
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _loading || !ready ? null : _pickImage,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(_imageBytes == null ? 'Fotoğraf' : 'Değiştir'),
                  ),
                  if (_imageBytes != null)
                    TextButton(
                      onPressed: _loading ? null : () => setState(() => _imageBytes = null),
                      child: const Text('Kaldır'),
                    ),
                ],
              ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _loading || !ready ? null : _runAnalysis,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_loading ? 'Bekleyin…' : 'Analiz et'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
            ],
            if (_result != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(_result!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(label: Text(label), onPressed: onTap);
  }
}

import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:uuid/uuid.dart';

import '../../../app/bootstrap/app_bootstrap.dart';
import '../../../core/data/supabase_auth_bootstrap.dart' show resolveTechnicianId;
import '../../../core/data/field_operations_repository.dart';
import '../../../core/data/supabase_field_service.dart';
import '../../../core/offline/application/sync_engine_notifier.dart';
import '../../../core/offline/infrastructure/providers/offline_providers.dart';
import '../../maintenance_schedule/application/maintenance_schedule_providers.dart';

/// TS EN 13015 özet form + biyometrik imza → Supabase `maintenance_reports`.
/// `work_order_id` ve `elevator_id` veritabanında gerçekten var olmalı (FK); demo UUID’ler
/// yalnızca yer tutucudur — panelden oluşturduğun kayıtların id’lerini yapıştır.
class MaintenanceFormPage extends ConsumerStatefulWidget {
  const MaintenanceFormPage({
    super.key,
    this.prefillElevatorId,
    this.prefillWorkOrderId,
  });

  /// NFC veya derin bağlantı ile doldurulabilir.
  final String? prefillElevatorId;
  final String? prefillWorkOrderId;

  static const routePath = '/maintenance';
  static const routeName = 'maintenance';

  @override
  ConsumerState<MaintenanceFormPage> createState() => _MaintenanceFormPageState();
}

class _MaintenanceFormPageState extends ConsumerState<MaintenanceFormPage> {
  final _draftId = const Uuid().v4();
  late final TextEditingController _woCtrl;
  late final TextEditingController _elevCtrl;
  final _remarksCtrl = TextEditingController();

  late final SignatureController _signatureController;
  late final ObjectDetector _objectDetector;

  bool _doorsOk = true;
  bool _machineRoomOk = true;
  bool _safetyGearOk = true;
  bool _overspeedOk = true;
  String? _detectionSummary;
  bool _detectBusy = false;

  @override
  void initState() {
    super.initState();
    _woCtrl = TextEditingController(
      text: widget.prefillWorkOrderId?.trim().isNotEmpty == true
          ? widget.prefillWorkOrderId!.trim()
          : '00000000-0000-4000-8000-000000000001',
    );
    _elevCtrl = TextEditingController(
      text: widget.prefillElevatorId?.trim().isNotEmpty == true
          ? widget.prefillElevatorId!.trim()
          : '00000000-0000-4000-8000-000000000002',
    );
    _signatureController = SignatureController(
      penStrokeWidth: 2.2,
      penColor: Colors.deepPurple,
      exportBackgroundColor: Colors.white,
    );
    _objectDetector = ObjectDetector(
      options: ObjectDetectorOptions(
        mode: DetectionMode.single,
        classifyObjects: true,
        multipleObjects: true,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_loadDraft());
    });
  }

  Future<void> _loadDraft() async {
    final mirror = ref.read(localMirrorRepositoryProvider);
    final d = await mirror.getMaintenanceDraft(_draftId);
    if (d == null || !mounted) return;
    final form = d['form_json'] as Map<String, Object?>?;
    if (form == null) return;
    setState(() {
      _doorsOk = form['doors_ok'] == true;
      _machineRoomOk = form['machine_room_ok'] == true;
      _safetyGearOk = form['safety_gear_ok'] == true;
      _overspeedOk = form['overspeed_ok'] == true;
      _remarksCtrl.text = form['remarks'] as String? ?? '';
    });
  }

  @override
  void dispose() {
    _woCtrl.dispose();
    _elevCtrl.dispose();
    _remarksCtrl.dispose();
    _signatureController.dispose();
    _objectDetector.close();
    super.dispose();
  }

  Map<String, Object?> _buildTsForm() {
    return {
      'ts_en_13015': {
        'landing_doors': {'visual_inspection_ok': _doorsOk},
        'machine_room': {'environment_ok': _machineRoomOk},
        'safety_gear': {'tested_ok': _safetyGearOk},
        'overspeed_governor': {'rope_condition_ok': _overspeedOk},
      },
      'remarks': _remarksCtrl.text.trim(),
      'completed_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Future<void> _saveDraft() async {
    final mirror = ref.read(localMirrorRepositoryProvider);
    await mirror.upsertMaintenanceDraft(
      id: _draftId,
      elevatorId: _elevCtrl.text.trim(),
      workOrderId: _woCtrl.text.trim(),
      formJson: _buildTsForm(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Taslak cihaza kaydedildi')),
      );
    }
  }

  Future<void> _runPartDetection() async {
    setState(() {
      _detectBusy = true;
      _detectionSummary = null;
    });
    try {
      final pick = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pick == null) return;
      final input = InputImage.fromFilePath(pick.path);
      final objs = await _objectDetector.processImage(input);
      final parts = objs
          .expand(
            (o) => o.labels.map((l) => '${l.text} (${(l.confidence * 100).toStringAsFixed(0)}%)'),
          )
          .join(', ');
      setState(() {
        _detectionSummary = parts.isEmpty ? 'Etiket bulunamadı' : parts;
      });
    } catch (e) {
      setState(() => _detectionSummary = 'Tespit hatası: $e');
    } finally {
      if (mounted) setState(() => _detectBusy = false);
    }
  }

  Future<void> _submit() async {
    final wo = _woCtrl.text.trim();
    final el = _elevCtrl.text.trim();
    if (wo.isEmpty || el.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('İş emri ve asansör UUID girin')),
      );
      return;
    }

    final form = _buildTsForm();
    String? sigHash;
    try {
      final png = await _signatureController.toPngBytes();
      if (png != null && png.isNotEmpty) {
        sigHash = sha256.convert(png).toString();
      }
    } catch (_) {
      sigHash = null;
    }

    final mirror = ref.read(localMirrorRepositoryProvider);
    await mirror.upsertMaintenanceDraft(
      id: _draftId,
      elevatorId: el,
      workOrderId: wo,
      formJson: form,
    );

    final reportId = const Uuid().v4();
    final now = DateTime.now().toUtc();
    final row = {
      'id': reportId,
      'work_order_id': wo,
      'elevator_id': el,
      'ts_en_13015_form': form,
      'biometric_signature_provider': 'local_signature_png_sha256',
      'biometric_signature_reference': _draftId,
      'biometric_signature_hash': sigHash,
      'biometric_signed_at': now.toIso8601String(),
      'submitted_at': now.toIso8601String(),
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    if (isSupabaseConfigured) {
      try {
        await ref.read(supabaseFieldServiceProvider).insertMaintenanceReport(row);
        ref.invalidate(recentMaintenanceReportsProvider);
        ref.invalidate(periodicDueElevatorsProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bakım raporu Supabase\'e kaydedildi')),
        );
        return;
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kayıt hatası: ${formatSupabaseError(e)}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    }

    final techId = resolveTechnicianId() ?? reportId;
    await mirror.enqueueRemoteMaintenanceInsert({
      ...row,
      'technician_id': techId,
    });
    await ref.read(syncEngineProvider.notifier).flushQueue();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Çevrimdışı: rapor yerelde; Supabase açılınca gönderilir'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(
          'TS EN 13015 özeti',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _woCtrl,
          decoration: const InputDecoration(
            labelText: 'İş emri UUID',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _elevCtrl,
          decoration: const InputDecoration(
            labelText: 'Asansör UUID',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          title: const Text('Kat kapıları — görsel kontrol'),
          value: _doorsOk,
          onChanged: (v) => setState(() => _doorsOk = v),
        ),
        SwitchListTile(
          title: const Text('Makine dairesi — ortam'),
          value: _machineRoomOk,
          onChanged: (v) => setState(() => _machineRoomOk = v),
        ),
        SwitchListTile(
          title: const Text('Güvenlik dişlisi'),
          value: _safetyGearOk,
          onChanged: (v) => setState(() => _safetyGearOk = v),
        ),
        SwitchListTile(
          title: const Text('Aşırı hız regülatörü / halat'),
          value: _overspeedOk,
          onChanged: (v) => setState(() => _overspeedOk = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _remarksCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Notlar',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Biyometrik imza (PNG özeti SHA-256 ile saklanır)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Signature(
            key: const Key('maint-signature'),
            controller: _signatureController,
            height: 200,
            backgroundColor: Colors.grey.shade200,
          ),
        ),
        TextButton(
          onPressed: () => _signatureController.clear(),
          child: const Text('İmzayı temizle'),
        ),
        const SizedBox(height: 16),
        Text(
          'ML Kit — parça tespiti (galeri)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: _detectBusy ? null : _runPartDetection,
          icon: _detectBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.image_search),
          label: const Text('Görsel seç ve tara'),
        ),
        if (_detectionSummary != null) ...[
          const SizedBox(height: 8),
          Text(_detectionSummary!, style: Theme.of(context).textTheme.bodyMedium),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saveDraft,
                child: const Text('Taslağı kaydet'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _submit,
                child: const Text('Supabase\'e gönder'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

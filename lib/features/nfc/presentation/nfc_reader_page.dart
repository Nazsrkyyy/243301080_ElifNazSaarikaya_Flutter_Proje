import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nfc_manager/nfc_manager.dart';

import '../../../core/data/demo_ids.dart';
import '../../../core/data/field_operations_repository.dart';
import '../../../core/data/supabase_field_service.dart';
import '../../../core/widgets/cyber_background.dart';
import '../../maintenance/presentation/maintenance_form_page.dart';
import '../../technician_panel/application/technician_panel_providers.dart';
import '../domain/elevator_nfc_match.dart';
import '../application/elevator_by_nfc_uid_provider.dart';
import '../application/nfc_tag_parser.dart';
import 'widgets/nfc_pulse_rings.dart';

/// Animasyonlu NFC okuma + Supabase `elevators.nfc_uid` eşlemesi.
class NfcReaderPage extends ConsumerStatefulWidget {
  const NfcReaderPage({super.key});

  static const routePath = '/nfc';
  static const routeName = 'nfc';

  @override
  ConsumerState<NfcReaderPage> createState() => _NfcReaderPageState();
}

class _NfcReaderPageState extends ConsumerState<NfcReaderPage> {
  bool _checking = true;
  bool _sessionActive = false;
  String? _fingerprint;
  String? _sessionError;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshAvailability());
  }

  Future<void> _refreshAvailability() async {
    setState(() => _checking = true);
    try {
      await NfcManager.instance.checkAvailability();
    } catch (_) {}
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _startSession() async {
    setState(() {
      _sessionError = null;
      _fingerprint = null;
      _sessionActive = true;
    });
    try {
      await NfcManager.instance.startSession(
        pollingOptions: {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
        alertMessageIos: 'Asansör NFC etiketini yaklaştırın',
        onDiscovered: (NfcTag tag) async {
          try {
            final fp = NfcTagParser.fingerprint(tag);
            await NfcManager.instance.stopSession();
            if (!mounted) return;
            setState(() {
              _fingerprint = fp;
              _sessionActive = false;
              if (fp == null) {
                _sessionError =
                    'Etiketten kimlik çıkarılamadı. NDEF yazılı bir etiket veya ISO14443-A/B deneyin.';
              }
            });
          } catch (e) {
            await NfcManager.instance.stopSession();
            if (mounted) {
              setState(() {
                _sessionError = '$e';
                _sessionActive = false;
              });
            }
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _sessionError = '$e';
          _sessionActive = false;
        });
      }
    }
  }

  Future<void> _stopSession() async {
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {}
    if (mounted) setState(() => _sessionActive = false);
  }

  @override
  void dispose() {
    unawaited(_stopSession());
    super.dispose();
  }

  void _runDemoRead() {
    setState(() {
      _fingerprint = DemoIds.nfcUid;
      _sessionError = null;
    });
  }

  void _clearResult() {
    setState(() {
      _fingerprint = null;
      _sessionError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lookup = _fingerprint != null && _fingerprint!.isNotEmpty
        ? ref.watch(elevatorByNfcUidProvider(_fingerprint!))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NFC'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _checking ? null : _refreshAvailability,
            icon: const Icon(Icons.refresh_outlined),
          ),
        ],
      ),
      body: CyberBackground(
        isDark: isDark,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: NfcPulseRings(
                    active: _sessionActive,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(height: 20),
                if (_checking)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  FilledButton.icon(
                    onPressed: _sessionActive ? null : _startSession,
                    icon: Icon(_sessionActive ? Icons.hourglass_top : Icons.nfc),
                    label: Text(_sessionActive ? 'Dinleniyor…' : 'Taramayı başlat'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _sessionActive ? _stopSession : null,
                    icon: const Icon(Icons.stop_circle_outlined),
                    label: const Text('Taramayı durdur'),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _runDemoRead,
                    icon: const Icon(Icons.science_outlined),
                    label: const Text('Demo etiket'),
                  ),
                ],
                if (_sessionError != null) ...[
                  const SizedBox(height: 16),
                  SelectableText(
                    _sessionError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                if (_fingerprint != null && _fingerprint!.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Okunan kimlik',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          _fingerprint!,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Panoya kopyala',
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: _fingerprint!));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Kopyalandı')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (lookup != null)
                    lookup.when(
                      data: (match) {
                        if (match == null) {
                          return _NoMatchCard(
                            onClear: _clearResult,
                            fingerprint: _fingerprint!,
                            onAfterBind: () {
                              ref.invalidate(elevatorByNfcUidProvider(_fingerprint!));
                            },
                          );
                        }
                        return _MatchCard(
                          match: match,
                          onOpenForm: () {
                            context.go(
                              Uri(
                                path: MaintenanceFormPage.routePath,
                                queryParameters: {'elevator_id': match.id},
                              ).toString(),
                            );
                          },
                          onClear: _clearResult,
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Text('Arama hatası: $e'),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.onOpenForm,
    required this.onClear,
  });

  final ElevatorNfcMatch match;
  final VoidCallback onOpenForm;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              match.buildingName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text('Durum: ${match.status}'),
            if (match.uavtCode != null) Text('UAVT: ${match.uavtCode}'),
            const SizedBox(height: 16),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: onOpenForm,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: const Text('Bakım formuna git'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onClear,
                  child: const Text('Temizle'),
                ),
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.06, curve: Curves.easeOutCubic);
  }
}

class _NoMatchCard extends ConsumerWidget {
  const _NoMatchCard({
    required this.fingerprint,
    required this.onClear,
    required this.onAfterBind,
  });

  final String fingerprint;
  final VoidCallback onClear;
  final VoidCallback onAfterBind;

  Future<void> _bindToElevator(BuildContext context, WidgetRef ref) async {
    final elevators = await ref.read(sahaElevatorsProvider.future);
    if (!context.mounted || elevators.isEmpty) return;

    String? selectedId = elevators.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSt) {
            return AlertDialog(
              title: const Text('Eşleştir'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(fingerprint),
                  const SizedBox(height: 12),
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Asansör'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedId,
                        items: elevators
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.id,
                                child: Text(
                                  '${e.buildingName ?? "Asansör"} · ${e.uavtCode ?? "—"}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setSt(() => selectedId = v),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
                FilledButton(
                  onPressed: selectedId == null ? null : () => Navigator.pop(ctx, true),
                  child: const Text('Eşleştir'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true || selectedId == null || !context.mounted) return;

    try {
      await ref.read(fieldOperationsRepositoryProvider).bindNfcToElevator(
            elevatorId: selectedId!,
            nfcUid: fingerprint,
          );
      ref.invalidate(sahaElevatorsProvider);
      onAfterBind();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(formatSupabaseError(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(fingerprint),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _bindToElevator(context, ref),
              icon: const Icon(Icons.link),
              label: const Text('Eşleştir'),
            ),
            TextButton(onPressed: onClear, child: const Text('Temizle')),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 350.ms);
  }
}

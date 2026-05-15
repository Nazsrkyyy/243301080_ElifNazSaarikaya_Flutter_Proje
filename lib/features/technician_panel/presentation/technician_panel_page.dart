import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/data/field_operations_repository.dart';
import '../../../core/data/supabase_field_service.dart';
import '../../../core/widgets/cyber_background.dart';
import '../../maintenance/presentation/maintenance_form_page.dart';
import '../../maintenance_schedule/application/maintenance_schedule_providers.dart';
import '../application/technician_panel_providers.dart';
import '../../../core/offline/domain/entities/local_elevator_entity.dart';

class TechnicianPanelPage extends ConsumerWidget {
  const TechnicianPanelPage({super.key});

  static const routePath = '/saha';
  static const routeName = 'saha';

  static final _dateFmt = DateFormat('d MMM yyyy', 'tr');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elevators = ref.watch(sahaElevatorsProvider);
    final workOrders = ref.watch(sahaWorkOrdersProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CyberBackground(
      isDark: isDark,
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showAddElevatorDialog(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('Asansör'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _showAddWorkOrderDialog(context, ref),
                          icon: const Icon(Icons.post_add),
                          label: const Text('İş emri'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Asansörler', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  elevators.when(
                    data: (list) => Column(
                      children: list
                          .map((e) => _ElevatorCard(e: e, dateFmt: _dateFmt))
                          .toList(),
                    ),
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('$e'),
                  ),
                  const SizedBox(height: 20),
                  Text('İş emirleri', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  workOrders.when(
                    data: (list) => Column(
                      children: list
                          .map(
                            (w) => Card(
                              child: ListTile(
                                title: Text(w.title),
                                subtitle: Text('${w.status} · ${w.priority}'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => context.go(
                                  Uri(
                                    path: MaintenanceFormPage.routePath,
                                    queryParameters: {
                                      'elevator_id': w.elevatorId,
                                      'work_order_id': w.id,
                                    },
                                  ).toString(),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (e, _) => Text('$e'),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(sahaElevatorsProvider);
    ref.invalidate(sahaWorkOrdersProvider);
    ref.invalidate(myActiveWorkOrdersProvider);
    ref.invalidate(periodicDueElevatorsProvider);
    ref.invalidate(recentMaintenanceReportsProvider);
    await ref.read(sahaElevatorsProvider.future);
  }

  Future<void> _showAddElevatorDialog(BuildContext context, WidgetRef ref) async {
    final serialCtrl = TextEditingController();
    final buildingCtrl = TextEditingController();
    final nfcCtrl = TextEditingController();
    final intervalCtrl = TextEditingController(text: '12');
    DateTime? lastInspection;
    DateTime? nextDue;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Asansör'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: serialCtrl,
                decoration: const InputDecoration(labelText: 'Seri no'),
              ),
              TextField(
                controller: buildingCtrl,
                decoration: const InputDecoration(labelText: 'Bina'),
              ),
              TextField(
                controller: nfcCtrl,
                decoration: const InputDecoration(labelText: 'NFC UID'),
              ),
              TextField(
                controller: intervalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Periyot (ay)'),
              ),
              StatefulBuilder(
                builder: (context, setSt) => Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Son bakım'),
                      subtitle: Text(
                        lastInspection == null
                            ? '—'
                            : DateFormat.yMMMd('tr').format(lastInspection!),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.calendar_today_outlined),
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: lastInspection ?? DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                          );
                          if (d != null) setSt(() => lastInspection = d);
                        },
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sıradaki'),
                      subtitle: Text(
                        nextDue == null
                            ? '—'
                            : DateFormat.yMMMd('tr').format(nextDue!),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.event_outlined),
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: nextDue ?? DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                          );
                          if (d != null) setSt(() => nextDue = d);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          FilledButton(
            onPressed: () {
              if (serialCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    if (submitted != true || !context.mounted) return;

    try {
      await ref.read(fieldOperationsRepositoryProvider).insertElevator(
            serialNumber: serialCtrl.text,
            buildingName: buildingCtrl.text,
            intervalMonths: int.tryParse(intervalCtrl.text.trim()) ?? 12,
            lastInspection: lastInspection,
            nextDue: nextDue,
            nfcUid: nfcCtrl.text.trim().isEmpty ? null : nfcCtrl.text,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Asansör Supabase\'e kaydedildi')),
      );
      await _refresh(ref);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kayıt hatası: ${formatSupabaseError(e)}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _showAddWorkOrderDialog(BuildContext context, WidgetRef ref) async {
    final list = await ref.read(sahaElevatorsProvider.future);
    if (!context.mounted || list.isEmpty) return;

    var elevatorId = list.first.id;
    final titleCtrl = TextEditingController();
    var priority = 'normal';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSt) => AlertDialog(
          title: const Text('İş emri'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Asansör'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: elevatorId,
                    items: list
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(
                              '${e.buildingName ?? "—"} · ${e.uavtCode ?? ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSt(() => elevatorId = v);
                    },
                  ),
                ),
              ),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Başlık'),
              ),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Öncelik'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: priority,
                    items: const [
                      DropdownMenuItem(value: 'low', child: Text('Düşük')),
                      DropdownMenuItem(value: 'normal', child: Text('Normal')),
                      DropdownMenuItem(value: 'high', child: Text('Yüksek')),
                    ],
                    onChanged: (v) {
                      if (v != null) setSt(() => priority = v);
                    },
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || !context.mounted) return;

    try {
      await ref.read(fieldOperationsRepositoryProvider).insertWorkOrder(
            elevatorId: elevatorId,
            title: titleCtrl.text,
            priority: priority,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('İş emri Supabase\'e kaydedildi')),
      );
      await _refresh(ref);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kayıt hatası: ${formatSupabaseError(e)}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

class _ElevatorCard extends StatelessWidget {
  const _ElevatorCard({required this.e, required this.dateFmt});

  final LocalElevatorEntity e;
  final DateFormat dateFmt;

  @override
  Widget build(BuildContext context) {
    final last = e.lastPeriodicInspectionAt;
    final next = e.nextPeriodicInspectionDueAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(e.buildingName ?? e.uavtCode ?? '—'),
        subtitle: Text(
          'Seri: ${e.uavtCode ?? "—"}\n'
          'NFC: ${e.nfcUid ?? "—"}\n'
          'Son: ${last != null ? dateFmt.format(last.toLocal()) : "—"} · '
          'Sıradaki: ${next != null ? dateFmt.format(next.toLocal()) : "—"}',
        ),
        isThreeLine: true,
        trailing: IconButton(
          icon: const Icon(Icons.fact_check_outlined),
          onPressed: () => context.go(
            Uri(
              path: MaintenanceFormPage.routePath,
              queryParameters: {'elevator_id': e.id},
            ).toString(),
          ),
        ),
      ),
    );
  }
}

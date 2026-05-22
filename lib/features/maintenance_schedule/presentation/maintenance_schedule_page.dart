import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/cyber_background.dart';
import '../../maintenance/presentation/maintenance_form_page.dart';
import '../../auth/application/auth_providers.dart';
import '../application/maintenance_schedule_providers.dart';
import '../domain/maintenance_schedule_models.dart';

class MaintenanceSchedulePage extends ConsumerWidget {
  const MaintenanceSchedulePage({super.key});

  static const routePath = '/bakim-takip';
  static const routeName = 'bakim-takip';

  static final _dateFmt = DateFormat('d MMM yyyy', 'tr');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workOrders = ref.watch(myActiveWorkOrdersProvider);
    final periodic = ref.watch(periodicDueElevatorsProvider);
    final recent = ref.watch(recentMaintenanceReportsProvider);
    final profile = ref.watch(currentUserProfileProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userName = profile.valueOrNull?['full_name'] as String?;

    return CyberBackground(
      isDark: isDark,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myActiveWorkOrdersProvider);
          ref.invalidate(periodicDueElevatorsProvider);
          ref.invalidate(recentMaintenanceReportsProvider);
          await ref.read(myActiveWorkOrdersProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    userName != null ? 'Merhaba, $userName' : 'Demo modu — tüm kayıtlar',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('İş emirleri', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  workOrders.when(
                    data: (list) => list.isEmpty
                        ? const SizedBox(height: 48)
                        : Column(
                            children: [
                              for (var i = 0; i < list.length; i++)
                                _WorkOrderCard(
                                  item: list[i],
                                  dateFmt: _dateFmt,
                                  animationIndex: i,
                                  onOpenForm: () => _openForm(context, list[i]),
                                ),
                            ],
                          ),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text('$e'),
                  ),
                  const SizedBox(height: 24),
                  Text('Periyodik', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  periodic.when(
                    data: (list) => list.isEmpty
                        ? const SizedBox(height: 48)
                        : Column(
                            children: [
                              for (var i = 0; i < list.length; i++)
                                _PeriodicDueCard(
                                  item: list[i],
                                  dateFmt: _dateFmt,
                                  animationIndex: i,
                                  onOpenForm: () =>
                                      _openFormElevatorOnly(context, list[i].elevatorId),
                                ),
                            ],
                          ),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text('$e'),
                  ),
                  const SizedBox(height: 24),
                  Text('Raporlar', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  recent.when(
                    data: (list) => list.isEmpty
                        ? const SizedBox(height: 48)
                        : Column(
                            children: [
                              for (var i = 0; i < list.length; i++)
                                _RecentReportTile(
                                  item: list[i],
                                  dateFmt: _dateFmt,
                                  animationIndex: i,
                                  onOpenForm: () => context.go(
                                    Uri(
                                      path: MaintenanceFormPage.routePath,
                                      queryParameters: {
                                        'elevator_id': list[i].elevatorId,
                                        'work_order_id': list[i].workOrderId,
                                      },
                                    ).toString(),
                                  ),
                                ),
                            ],
                          ),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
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

  void _openForm(BuildContext context, WorkOrderScheduleItem w) {
    context.go(
      Uri(
        path: MaintenanceFormPage.routePath,
        queryParameters: {
          'work_order_id': w.id,
          'elevator_id': w.elevatorId,
        },
      ).toString(),
    );
  }

  void _openFormElevatorOnly(BuildContext context, String elevatorId) {
    context.go(
      Uri(
        path: MaintenanceFormPage.routePath,
        queryParameters: {'elevator_id': elevatorId},
      ).toString(),
    );
  }
}

class _WorkOrderCard extends StatelessWidget {
  const _WorkOrderCard({
    required this.item,
    required this.dateFmt,
    required this.animationIndex,
    required this.onOpenForm,
  });

  final WorkOrderScheduleItem item;
  final DateFormat dateFmt;
  final int animationIndex;
  final VoidCallback onOpenForm;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final scheduled = item.scheduledAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onOpenForm,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  _Chip(label: item.priority),
                ],
              ),
              if (item.buildingName != null) ...[
                const SizedBox(height: 4),
                Text(item.buildingName!),
              ],
              const SizedBox(height: 6),
              Text(
                scheduled != null ? dateFmt.format(scheduled) : 'Plan yok',
                style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
              ),
              Text('Durum: ${item.status}'),
            ],
          ),
        ),
      ),
    )
        .animate(delay: (50 * animationIndex).ms)
        .fadeIn(duration: 350.ms);
  }
}

class _PeriodicDueCard extends StatelessWidget {
  const _PeriodicDueCard({
    required this.item,
    required this.dateFmt,
    required this.animationIndex,
    required this.onOpenForm,
  });

  final PeriodicDueItem item;
  final DateFormat dateFmt;
  final int animationIndex;
  final VoidCallback onOpenForm;

  @override
  Widget build(BuildContext context) {
    final next = item.nextDueAt;
    final overdue = next != null && next.isBefore(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: overdue ? scheme.errorContainer.withValues(alpha: 0.35) : null,
      child: InkWell(
        onTap: onOpenForm,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.buildingName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text('Durum: ${item.status}'),
              const SizedBox(height: 6),
              Text(
                'Son: ${item.lastInspectionAt != null ? dateFmt.format(item.lastInspectionAt!) : "—"}',
              ),
              Text(
                'Sıradaki: ${next != null ? dateFmt.format(next) : "—"}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: overdue ? scheme.error : scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate(delay: (50 * animationIndex).ms)
        .fadeIn(duration: 350.ms);
  }
}

class _RecentReportTile extends StatelessWidget {
  const _RecentReportTile({
    required this.item,
    required this.dateFmt,
    required this.animationIndex,
    required this.onOpenForm,
  });

  final RecentReportItem item;
  final DateFormat dateFmt;
  final int animationIndex;
  final VoidCallback onOpenForm;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(item.buildingName),
        subtitle: Text(dateFmt.format(item.submittedAt)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpenForm,
      ),
    )
        .animate(delay: (40 * animationIndex).ms)
        .fadeIn(duration: 320.ms);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/shift_calculator.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:rotaflow/utils/formatters.dart';
import 'package:rotaflow/widgets/shift_editor_sheet.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.appState});

  final AppState appState;

  Future<void> _addManualShift(BuildContext context) async {
    final created = await ShiftEditorSheet.show(
      context,
      recentCompanies: appState.recentCompanies,
      recentPlates: appState.recentPlates,
      defaultVehicleType: appState.profile.defaultVehicleType,
      defaultPlate:
          appState.profile.plateFor(appState.profile.defaultVehicleType),
      defaultStartTime: appState.profile.workPeriodStart,
      defaultEndTime: appState.profile.workPeriodEnd,
    );
    if (created != null) {
      await appState.upsertShift(created);
    }
  }

  Future<void> _editShift(BuildContext context, WorkShift shift) async {
    final updated = await ShiftEditorSheet.show(
      context,
      initialShift: shift,
      recentCompanies: appState.recentCompanies,
      recentPlates: appState.recentPlates,
      defaultVehicleType: appState.profile.defaultVehicleType,
      defaultPlate:
          appState.profile.plateFor(appState.profile.defaultVehicleType),
      defaultStartTime: appState.profile.workPeriodStart,
      defaultEndTime: appState.profile.workPeriodEnd,
    );
    if (updated != null) {
      await appState.upsertShift(updated);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WorkShift shift) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: Text(
          'Deseja remover a jornada do dia ${AppFormatters.date(shift.startTime)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await appState.deleteShift(shift.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shifts = appState.shifts;
    final profile = appState.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addManualShift(context),
        icon: const Icon(Icons.add),
        label: const Text('Lançar dia'),
      ),
      body: shifts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 64,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Nenhuma jornada registrada',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Inicie uma jornada na aba Jornada ou toque em "Lançar dia" para registrar manualmente.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: shifts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final shift = shifts[index];
                final summary = ShiftCalculator.calculateShift(shift, profile);
                final timeRange = shift.endTime != null
                    ? '${AppFormatters.time(shift.startTime)} - ${AppFormatters.time(shift.endTime!)}'
                    : '${AppFormatters.time(shift.startTime)} - em andamento';

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _editShift(context, shift),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                AppFormatters.date(shift.startTime),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                timeRange,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Excluir',
                                onPressed: () => _confirmDelete(context, shift),
                                icon: const Icon(Icons.delete_outline, size: 20),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              _InfoPill(
                                icon: shift.usouMoto
                                    ? Icons.two_wheeler
                                    : Icons.directions_car,
                                text: shift.resumoVeiculos,
                              ),
                              _InfoPill(
                                icon: Icons.route_outlined,
                                text: !shift.usouMoto
                                    ? 'Sem KM (carro)'
                                    : (shift.usouAmbosVeiculos
                                        ? '${AppFormatters.km(summary.distanceKm)} (moto)'
                                        : AppFormatters.km(summary.distanceKm)),
                              ),
                              _InfoPill(
                                icon: Icons.schedule_outlined,
                                text: AppFormatters.duration(
                                  summary.workedDuration,
                                ),
                              ),
                              _InfoPill(
                                icon: Icons.pause_circle_outline,
                                text:
                                    '${summary.stopsCount} paradas (${AppFormatters.duration(summary.totalStopsDuration)})',
                              ),
                              if (summary.overtimeDuration > Duration.zero)
                                _InfoPill(
                                  icon: Icons.bolt_rounded,
                                  text:
                                      'Extra: ${AppFormatters.duration(summary.overtimeDuration)} (${AppFormatters.currency(summary.overtimePay)})',
                                  highlight: true,
                                ),
                            ],
                          ),
                          if (shift.stops.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            ...shift.stops.map((stop) {
                              final out = stop.endTime != null
                                  ? 'Saída ${AppFormatters.time(stop.endTime!)}'
                                  : 'no local';
                              final switchLabel = stop.switchedToVehicleType != null
                                  ? ' • Troca p/ ${stop.switchedToVehicleType!.label}'
                                      '${(stop.switchedToVehiclePlate ?? '').isNotEmpty ? ' (${stop.switchedToVehiclePlate})' : ''}'
                                  : '';
                              return Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '• ${stop.reason}: Chegada ${AppFormatters.time(stop.startTime)} • $out$switchLabel',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.text,
    this.highlight = false,
  });

  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? colors.secondaryContainer
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: highlight
                ? colors.onSecondaryContainer
                : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(
              color: highlight ? colors.onSecondaryContainer : colors.onSurface,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:rotaflow/models/shift_summary.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/utils/formatters.dart';

class ReportFormatter {
  const ReportFormatter._();

  static const _monthNames = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static String monthLabel(DateTime monthDate) {
    final name = _monthNames[monthDate.month - 1];
    return '$name/${monthDate.year}';
  }

  static String buildWhatsAppReport({
    required PeriodReportSummary report,
    required UserProfile profile,
    required DateTime monthDate,
    bool includeDailyDetails = true,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('*RELATÓRIO MENSAL - ${monthLabel(monthDate).toUpperCase()}*');

    if (profile.driverName.trim().isNotEmpty) {
      buffer.writeln('Motorista: ${profile.driverName.trim()}');
    }
    if (profile.vehicleInfo.trim().isNotEmpty) {
      buffer.writeln('Veículo: ${profile.vehicleInfo.trim()}');
    }
    buffer.writeln('Dias selecionados: ${report.totalDays}');
    buffer.writeln('');

    if (includeDailyDetails && report.shifts.isNotEmpty) {
      buffer.writeln('*Resumo por dia:*');
      // Sort chronologically in the report message.
      final indexed = List.generate(report.shifts.length, (i) => i)
        ..sort(
          (a, b) => report.shifts[a].startTime.compareTo(
            report.shifts[b].startTime,
          ),
        );

      for (final i in indexed) {
        final shift = report.shifts[i];
        final summary = report.shiftSummaries[i];
        final endLabel = shift.endTime != null
            ? AppFormatters.time(shift.endTime!)
            : 'em andamento';
        final extraPart = summary.overtimeDuration > Duration.zero
            ? ' | Extra: ${AppFormatters.duration(summary.overtimeDuration)}'
            : '';
        final vehicleDesc = shift.vehiclePlate.isNotEmpty
            ? '${shift.vehicleType.label} (${shift.vehiclePlate})'
            : shift.vehicleType.label;
        final kmPart = summary.distanceKm > 0 || shift.vehicleType.tracksKm
            ? AppFormatters.km(summary.distanceKm)
            : 'Sem KM (carro)';
        buffer.writeln(
          '• ${AppFormatters.date(shift.startTime)} '
          '(${AppFormatters.time(shift.startTime)}-$endLabel) [$vehicleDesc]: '
          '$kmPart | ${AppFormatters.duration(summary.workedDuration)}$extraPart',
        );
        for (final stop in shift.stops) {
          final departureLabel = stop.endTime != null
              ? 'Saída ${AppFormatters.time(stop.endTime!)}'
              : 'no local';
          final switchLabel = stop.switchedToVehicleType != null
              ? ' | Troca p/ ${stop.switchedToVehicleType!.label}'
                  '${(stop.switchedToVehiclePlate ?? '').isNotEmpty ? ' (${stop.switchedToVehiclePlate})' : ''}'
              : '';
          buffer.writeln(
            '   - ${stop.reason}: Chegada ${AppFormatters.time(stop.startTime)} | $departureLabel$switchLabel',
          );
        }
      }
      buffer.writeln('');
    }

    buffer.writeln('*Totais do período:*');
    buffer.writeln('• KM percorridos: ${AppFormatters.km(report.totalDistanceKm)}');
    buffer.writeln(
      '• Horas trabalhadas: ${AppFormatters.duration(report.totalWorkedDuration)}',
    );
    buffer.writeln(
      '• Paradas (${report.totalStopsCount}): ${AppFormatters.duration(report.totalStopsDuration)}',
    );
    buffer.writeln(
      '• Horas extras: ${AppFormatters.duration(report.totalOvertimeDuration)}',
    );
    buffer.writeln('');
    buffer.writeln('*Fechamento financeiro:*');
    buffer.writeln(
      '• Contrato mensal: ${AppFormatters.currency(report.contractValue)}',
    );
    buffer.writeln(
      '• Horas extras (${AppFormatters.currency(profile.overtimeHourlyRate)}/h): '
      '${AppFormatters.currency(report.totalOvertimePay)}',
    );
    buffer.writeln(
      '*TOTAL GERAL: ${AppFormatters.currency(report.grandTotalPay)}*',
    );

    return buffer.toString().trimRight();
  }
}

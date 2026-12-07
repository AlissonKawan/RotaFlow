import 'package:rotaflow/models/work_shift.dart';

class ShiftSummary {
  const ShiftSummary({
    required this.totalDuration,
    required this.totalStopsDuration,
    required this.deductedStopsDuration,
    required this.workedDuration,
    required this.overtimeDuration,
    required this.overtimePay,
    required this.distanceKm,
    required this.stopsCount,
  });

  final Duration totalDuration;
  final Duration totalStopsDuration;
  final Duration deductedStopsDuration;
  final Duration workedDuration;
  final Duration overtimeDuration;
  final double overtimePay;
  final double distanceKm;
  final int stopsCount;
}

class PeriodReportSummary {
  const PeriodReportSummary({
    required this.shifts,
    required this.shiftSummaries,
    required this.totalDistanceKm,
    required this.totalWorkedDuration,
    required this.totalStopsDuration,
    required this.totalOvertimeDuration,
    required this.totalOvertimePay,
    required this.contractValue,
    required this.totalStopsCount,
  });

  final List<WorkShift> shifts;
  final List<ShiftSummary> shiftSummaries;
  final double totalDistanceKm;
  final Duration totalWorkedDuration;
  final Duration totalStopsDuration;
  final Duration totalOvertimeDuration;
  final double totalOvertimePay;
  final double contractValue;
  final int totalStopsCount;

  double get grandTotalPay => contractValue + totalOvertimePay;

  int get totalDays => shifts.length;
}

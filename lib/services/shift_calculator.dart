import 'package:rotaflow/models/shift_summary.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';

class ShiftCalculator {
  const ShiftCalculator._();

  static ShiftSummary calculateShift(
    WorkShift shift,
    UserProfile profile, {
    DateTime? now,
  }) {
    final referenceTime = shift.endTime ?? now ?? DateTime.now();
    final rawTotal = referenceTime.difference(shift.startTime);
    final totalDuration = rawTotal.isNegative ? Duration.zero : rawTotal;

    var totalStopsDuration = Duration.zero;
    var deductedStopsDuration = Duration.zero;

    for (final stop in shift.stops) {
      final stopDuration = stop.durationAt(referenceTime);
      totalStopsDuration += stopDuration;

      final shouldDeduct =
          stop.deductFromWorkedTime ?? profile.deductStopsFromWorkedTime;
      if (shouldDeduct) {
        deductedStopsDuration += stopDuration;
      }
    }

    final rawWorked = totalDuration - deductedStopsDuration;
    final workedDuration = rawWorked.isNegative ? Duration.zero : rawWorked;

    final overtimeDuration = _calculateOvertime(
      shift: shift,
      profile: profile,
      referenceTime: referenceTime,
      workedDuration: workedDuration,
    );

    final hourlyRate =
        profile.overtimeHourlyRate < 0 ? 0.0 : profile.overtimeHourlyRate;
    final overtimePay = (overtimeDuration.inMinutes / 60.0) * hourlyRate;

    return ShiftSummary(
      totalDuration: totalDuration,
      totalStopsDuration: totalStopsDuration,
      deductedStopsDuration: deductedStopsDuration,
      workedDuration: workedDuration,
      overtimeDuration: overtimeDuration,
      overtimePay: overtimePay,
      distanceKm: shift.distanceKm ?? 0.0,
      stopsCount: shift.stops.length,
    );
  }

  static Duration _calculateOvertime({
    required WorkShift shift,
    required UserProfile profile,
    required DateTime referenceTime,
    required Duration workedDuration,
  }) {
    if (profile.overtimeRuleType == OvertimeRuleType.afterDuration) {
      final rawOvertime = workedDuration - profile.overtimeThreshold;
      return rawOvertime.isNegative ? Duration.zero : rawOvertime;
    }

    final cutoff = _overtimeCutoffForShift(shift, profile);
    if (!referenceTime.isAfter(cutoff)) {
      return Duration.zero;
    }

    final effectiveStart =
        shift.startTime.isAfter(cutoff) ? shift.startTime : cutoff;
    var overtime = referenceTime.difference(effectiveStart);

    // Subtract any personal breaks overlapping the overtime window.
    for (final stop in shift.stops) {
      final shouldDeduct =
          stop.deductFromWorkedTime ?? profile.deductStopsFromWorkedTime;
      if (!shouldDeduct) continue;

      final stopEnd = stop.endTime ?? referenceTime;
      final overlapStart =
          stop.startTime.isAfter(effectiveStart) ? stop.startTime : effectiveStart;
      final overlapEnd = stopEnd.isBefore(referenceTime) ? stopEnd : referenceTime;
      if (overlapEnd.isAfter(overlapStart)) {
        overtime -= overlapEnd.difference(overlapStart);
      }
    }

    return overtime.isNegative ? Duration.zero : overtime;
  }

  static DateTime _overtimeCutoffForShift(WorkShift shift, UserProfile profile) {
    final startParts = profile.workPeriodStart.split(':');
    final periodStartHour =
        startParts.isNotEmpty ? int.tryParse(startParts[0]) ?? 8 : 8;
    final periodStartMinute =
        startParts.length > 1 ? int.tryParse(startParts[1]) ?? 0 : 0;

    final overtimeParts = profile.overtimeStartTime.split(':');
    final otHour =
        overtimeParts.isNotEmpty ? int.tryParse(overtimeParts[0]) ?? 18 : 18;
    final otMinute =
        overtimeParts.length > 1 ? int.tryParse(overtimeParts[1]) ?? 0 : 0;

    var cutoff = DateTime(
      shift.startTime.year,
      shift.startTime.month,
      shift.startTime.day,
      otHour.clamp(0, 23),
      otMinute.clamp(0, 59),
    );

    final periodStartMinutes = periodStartHour * 60 + periodStartMinute;
    final otMinutes = otHour * 60 + otMinute;
    // Overnight shift (e.g. 22:00 -> 06:00): overtime cutoff falls on next day.
    if (otMinutes < periodStartMinutes) {
      cutoff = cutoff.add(const Duration(days: 1));
    }
    return cutoff;
  }

  static PeriodReportSummary calculatePeriod(
    List<WorkShift> shifts,
    UserProfile profile, {
    DateTime? now,
  }) {
    final summaries = <ShiftSummary>[];
    var totalDistanceKm = 0.0;
    var totalWorkedDuration = Duration.zero;
    var totalStopsDuration = Duration.zero;
    var totalOvertimeDuration = Duration.zero;
    var totalOvertimePay = 0.0;
    var totalStopsCount = 0;

    for (final shift in shifts) {
      final summary = calculateShift(shift, profile, now: now);
      summaries.add(summary);
      totalDistanceKm += summary.distanceKm;
      totalWorkedDuration += summary.workedDuration;
      totalStopsDuration += summary.totalStopsDuration;
      totalOvertimeDuration += summary.overtimeDuration;
      totalOvertimePay += summary.overtimePay;
      totalStopsCount += summary.stopsCount;
    }

    final contractValue =
        profile.monthlyContractValue < 0 ? 0.0 : profile.monthlyContractValue;

    return PeriodReportSummary(
      shifts: List.unmodifiable(shifts),
      shiftSummaries: List.unmodifiable(summaries),
      totalDistanceKm: totalDistanceKm,
      totalWorkedDuration: totalWorkedDuration,
      totalStopsDuration: totalStopsDuration,
      totalOvertimeDuration: totalOvertimeDuration,
      totalOvertimePay: totalOvertimePay,
      contractValue: contractValue,
      totalStopsCount: totalStopsCount,
    );
  }
}

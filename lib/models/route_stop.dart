import 'package:rotaflow/models/vehicle_type.dart';

class RouteStop {
  const RouteStop({
    required this.id,
    required this.startTime,
    this.endTime,
    this.reason = 'Parada',
    this.notes = '',
    this.deductFromWorkedTime,
    this.switchedToVehicleType,
    this.switchedToVehiclePlate,
    this.previousVehicleEndOdometerKm,
    this.newVehicleStartOdometerKm,
  });

  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final String reason;
  final String notes;

  /// Optional per-stop override. When null, falls back to UserProfile setting.
  final bool? deductFromWorkedTime;

  /// Optional vehicle switch happening at this stop.
  final VehicleType? switchedToVehicleType;
  final String? switchedToVehiclePlate;
  final double? previousVehicleEndOdometerKm;
  final double? newVehicleStartOdometerKm;

  bool get isOngoing => endTime == null;
  bool get hasVehicleSwitch => switchedToVehicleType != null;

  Duration durationAt(DateTime referenceTime) {
    final effectiveEnd = endTime ?? referenceTime;
    final diff = effectiveEnd.difference(startTime);
    return diff.isNegative ? Duration.zero : diff;
  }

  RouteStop copyWith({
    String? id,
    DateTime? startTime,
    DateTime? endTime,
    bool clearEndTime = false,
    String? reason,
    String? notes,
    bool? deductFromWorkedTime,
    bool clearDeductOverride = false,
    VehicleType? switchedToVehicleType,
    bool clearVehicleSwitch = false,
    String? switchedToVehiclePlate,
    double? previousVehicleEndOdometerKm,
    bool clearPreviousEndKm = false,
    double? newVehicleStartOdometerKm,
    bool clearNewStartKm = false,
  }) {
    return RouteStop(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      deductFromWorkedTime: clearDeductOverride
          ? null
          : (deductFromWorkedTime ?? this.deductFromWorkedTime),
      switchedToVehicleType: clearVehicleSwitch
          ? null
          : (switchedToVehicleType ?? this.switchedToVehicleType),
      switchedToVehiclePlate: clearVehicleSwitch
          ? null
          : (switchedToVehiclePlate ?? this.switchedToVehiclePlate),
      previousVehicleEndOdometerKm: clearVehicleSwitch || clearPreviousEndKm
          ? null
          : (previousVehicleEndOdometerKm ?? this.previousVehicleEndOdometerKm),
      newVehicleStartOdometerKm: clearVehicleSwitch || clearNewStartKm
          ? null
          : (newVehicleStartOdometerKm ?? this.newVehicleStartOdometerKm),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'reason': reason,
      'notes': notes,
      'deductFromWorkedTime': deductFromWorkedTime,
      'switchedToVehicleType': switchedToVehicleType?.name,
      'switchedToVehiclePlate': switchedToVehiclePlate,
      'previousVehicleEndOdometerKm': previousVehicleEndOdometerKm,
      'newVehicleStartOdometerKm': newVehicleStartOdometerKm,
    };
  }

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final rawSwitchType = json['switchedToVehicleType'] as String?;
    return RouteStop(
      id: json['id'] as String,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: json['endTime'] != null
          ? DateTime.parse(json['endTime'] as String)
          : null,
      reason: json['reason'] as String? ?? 'Parada',
      notes: json['notes'] as String? ?? '',
      deductFromWorkedTime: json['deductFromWorkedTime'] as bool?,
      switchedToVehicleType:
          rawSwitchType != null ? VehicleType.fromName(rawSwitchType) : null,
      switchedToVehiclePlate: json['switchedToVehiclePlate'] as String?,
      previousVehicleEndOdometerKm:
          (json['previousVehicleEndOdometerKm'] as num?)?.toDouble(),
      newVehicleStartOdometerKm:
          (json['newVehicleStartOdometerKm'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RouteStop &&
        other.id == id &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.reason == reason &&
        other.notes == notes &&
        other.deductFromWorkedTime == deductFromWorkedTime &&
        other.switchedToVehicleType == switchedToVehicleType &&
        other.switchedToVehiclePlate == switchedToVehiclePlate &&
        other.previousVehicleEndOdometerKm == previousVehicleEndOdometerKm &&
        other.newVehicleStartOdometerKm == newVehicleStartOdometerKm;
  }

  @override
  int get hashCode => Object.hash(
        id,
        startTime,
        endTime,
        reason,
        notes,
        deductFromWorkedTime,
        switchedToVehicleType,
        switchedToVehiclePlate,
        previousVehicleEndOdometerKm,
        newVehicleStartOdometerKm,
      );
}

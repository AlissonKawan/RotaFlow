import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/vehicle_type.dart';

class WorkShift {
  const WorkShift({
    required this.id,
    required this.startTime,
    this.endTime,
    this.vehicleType = VehicleType.moto,
    this.vehiclePlate = '',
    this.startOdometerKm,
    this.endOdometerKm,
    this.stops = const [],
    this.notes = '',
  });

  final String id;
  final DateTime startTime;
  final DateTime? endTime;
  final VehicleType vehicleType;
  final String vehiclePlate;
  final double? startOdometerKm;
  final double? endOdometerKm;
  final List<RouteStop> stops;
  final String notes;

  bool get isOngoing => endTime == null;

  RouteStop? get ongoingStop {
    for (final stop in stops) {
      if (stop.isOngoing) return stop;
    }
    return null;
  }

  /// Current active vehicle (considering any vehicle switches in stops).
  VehicleType get currentVehicleType {
    for (final stop in stops.reversed) {
      if (stop.switchedToVehicleType != null) {
        return stop.switchedToVehicleType!;
      }
    }
    return vehicleType;
  }

  /// Current active plate (considering any vehicle switches in stops).
  String get currentVehiclePlate {
    for (final stop in stops.reversed) {
      if (stop.switchedToVehicleType != null) {
        return stop.switchedToVehiclePlate ?? '';
      }
    }
    return vehiclePlate;
  }

  /// Start KM of the current active vehicle segment (for validation when finishing).
  double? get currentSegmentStartKm {
    for (final stop in stops.reversed) {
      if (stop.switchedToVehicleType != null) {
        return stop.newVehicleStartOdometerKm;
      }
    }
    return startOdometerKm;
  }

  /// Calculates total KM traveled ONLY on motorcycle segments.
  /// Car segments never count toward KM.
  double? get distanceKm {
    var currentType = vehicleType;
    var segmentStartKm = startOdometerKm;
    var totalMotoKm = 0.0;
    var hasMotoSegment = false;

    for (final stop in stops) {
      if (stop.switchedToVehicleType != null) {
        if (currentType.tracksKm &&
            segmentStartKm != null &&
            stop.previousVehicleEndOdometerKm != null) {
          final diff = stop.previousVehicleEndOdometerKm! - segmentStartKm;
          if (diff > 0) totalMotoKm += diff;
          hasMotoSegment = true;
        }
        currentType = stop.switchedToVehicleType!;
        segmentStartKm = stop.newVehicleStartOdometerKm;
      }
    }

    if (currentType.tracksKm &&
        segmentStartKm != null &&
        endOdometerKm != null) {
      final diff = endOdometerKm! - segmentStartKm;
      if (diff > 0) totalMotoKm += diff;
      hasMotoSegment = true;
    }

    if (!hasMotoSegment) {
      return vehicleType.tracksKm ? null : 0.0;
    }
    return totalMotoKm;
  }

  WorkShift copyWith({
    String? id,
    DateTime? startTime,
    DateTime? endTime,
    bool clearEndTime = false,
    VehicleType? vehicleType,
    String? vehiclePlate,
    double? startOdometerKm,
    bool clearStartOdometer = false,
    double? endOdometerKm,
    bool clearEndOdometer = false,
    List<RouteStop>? stops,
    String? notes,
  }) {
    return WorkShift(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      vehicleType: vehicleType ?? this.vehicleType,
      vehiclePlate: vehiclePlate ?? this.vehiclePlate,
      startOdometerKm: clearStartOdometer
          ? null
          : (startOdometerKm ?? this.startOdometerKm),
      endOdometerKm:
          clearEndOdometer ? null : (endOdometerKm ?? this.endOdometerKm),
      stops: stops ?? this.stops,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'vehicleType': vehicleType.name,
      'vehiclePlate': vehiclePlate,
      'startOdometerKm': startOdometerKm,
      'endOdometerKm': endOdometerKm,
      'stops': stops.map((stop) => stop.toJson()).toList(),
      'notes': notes,
    };
  }

  factory WorkShift.fromJson(Map<String, dynamic> json) {
    final rawStops = json['stops'] as List<dynamic>? ?? const [];
    return WorkShift(
      id: json['id'] as String,
      startTime: DateTime.parse(json['startTime'] as String),
      endTime: json['endTime'] != null
          ? DateTime.parse(json['endTime'] as String)
          : null,
      vehicleType: VehicleType.fromName(json['vehicleType'] as String?),
      vehiclePlate: json['vehiclePlate'] as String? ?? '',
      startOdometerKm: (json['startOdometerKm'] as num?)?.toDouble(),
      endOdometerKm: (json['endOdometerKm'] as num?)?.toDouble(),
      stops: rawStops
          .map((item) => RouteStop.fromJson(item as Map<String, dynamic>))
          .toList(),
      notes: json['notes'] as String? ?? '',
    );
  }
}

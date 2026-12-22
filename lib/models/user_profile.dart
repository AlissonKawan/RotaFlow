import 'package:rotaflow/models/vehicle_type.dart';

enum OvertimeRuleType {
  afterTime,
  afterDuration;

  static OvertimeRuleType fromName(String? raw) {
    if (raw == 'afterDuration') return OvertimeRuleType.afterDuration;
    return OvertimeRuleType.afterTime;
  }
}

class UserProfile {
  const UserProfile({
    this.driverName = '',
    this.vehicleInfo = '',
    this.carPlate = '',
    this.defaultVehicleType = VehicleType.moto,
    this.workPeriodStart = '08:00',
    this.workPeriodEnd = '17:00',
    this.overtimeRuleType = OvertimeRuleType.afterTime,
    this.overtimeStartTime = '18:00',
    this.overtimeThresholdMinutes = 480,
    this.overtimeHourlyRate = 0.0,
    this.monthlyContractValue = 0.0,
    this.deductStopsFromWorkedTime = true,
    this.cabecalhoServico = 'JNS EXPRESS ⚫🩵',
  });

  factory UserProfile.defaults() => const UserProfile();

  final String driverName;
  final String vehicleInfo;
  final String carPlate;
  final VehicleType defaultVehicleType;
  final String workPeriodStart;
  final String workPeriodEnd;
  final OvertimeRuleType overtimeRuleType;
  final String overtimeStartTime;
  final int overtimeThresholdMinutes;
  final double overtimeHourlyRate;
  final double monthlyContractValue;
  final bool deductStopsFromWorkedTime;
  final String cabecalhoServico;

  Duration get overtimeThreshold =>
      Duration(minutes: overtimeThresholdMinutes < 0 ? 0 : overtimeThresholdMinutes);

  String get overtimeRuleLabel => switch (overtimeRuleType) {
        OvertimeRuleType.afterTime => 'às $overtimeStartTime',
        OvertimeRuleType.afterDuration =>
          'após ${overtimeThreshold.inHours}h ${(overtimeThreshold.inMinutes % 60).toString().padLeft(2, '0')}min',
      };

  String plateFor(VehicleType type) {
    return switch (type) {
      VehicleType.moto => vehicleInfo.trim(),
      VehicleType.carro => carPlate.trim().isNotEmpty
          ? carPlate.trim()
          : (defaultVehicleType == VehicleType.carro ? vehicleInfo.trim() : ''),
    };
  }

  UserProfile copyWith({
    String? driverName,
    String? vehicleInfo,
    String? carPlate,
    VehicleType? defaultVehicleType,
    String? workPeriodStart,
    String? workPeriodEnd,
    OvertimeRuleType? overtimeRuleType,
    String? overtimeStartTime,
    int? overtimeThresholdMinutes,
    double? overtimeHourlyRate,
    double? monthlyContractValue,
    bool? deductStopsFromWorkedTime,
    String? cabecalhoServico,
  }) {
    return UserProfile(
      driverName: driverName ?? this.driverName,
      vehicleInfo: vehicleInfo ?? this.vehicleInfo,
      carPlate: carPlate ?? this.carPlate,
      defaultVehicleType: defaultVehicleType ?? this.defaultVehicleType,
      workPeriodStart: workPeriodStart ?? this.workPeriodStart,
      workPeriodEnd: workPeriodEnd ?? this.workPeriodEnd,
      overtimeRuleType: overtimeRuleType ?? this.overtimeRuleType,
      overtimeStartTime: overtimeStartTime ?? this.overtimeStartTime,
      overtimeThresholdMinutes:
          overtimeThresholdMinutes ?? this.overtimeThresholdMinutes,
      overtimeHourlyRate: overtimeHourlyRate ?? this.overtimeHourlyRate,
      monthlyContractValue: monthlyContractValue ?? this.monthlyContractValue,
      deductStopsFromWorkedTime:
          deductStopsFromWorkedTime ?? this.deductStopsFromWorkedTime,
      cabecalhoServico: cabecalhoServico ?? this.cabecalhoServico,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'driverName': driverName,
      'vehicleInfo': vehicleInfo,
      'carPlate': carPlate,
      'defaultVehicleType': defaultVehicleType.name,
      'workPeriodStart': workPeriodStart,
      'workPeriodEnd': workPeriodEnd,
      'overtimeRuleType': overtimeRuleType.name,
      'overtimeStartTime': overtimeStartTime,
      'overtimeThresholdMinutes': overtimeThresholdMinutes,
      'overtimeHourlyRate': overtimeHourlyRate,
      'monthlyContractValue': monthlyContractValue,
      'deductStopsFromWorkedTime': deductStopsFromWorkedTime,
      'cabecalhoServico': cabecalhoServico,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      driverName: json['driverName'] as String? ?? '',
      vehicleInfo: json['vehicleInfo'] as String? ?? '',
      carPlate: json['carPlate'] as String? ?? '',
      defaultVehicleType:
          VehicleType.fromName(json['defaultVehicleType'] as String?),
      workPeriodStart: json['workPeriodStart'] as String? ?? '08:00',
      workPeriodEnd: json['workPeriodEnd'] as String? ?? '17:00',
      overtimeRuleType:
          OvertimeRuleType.fromName(json['overtimeRuleType'] as String?),
      overtimeStartTime: json['overtimeStartTime'] as String? ?? '18:00',
      overtimeThresholdMinutes:
          (json['overtimeThresholdMinutes'] as num?)?.toInt() ?? 480,
      overtimeHourlyRate:
          (json['overtimeHourlyRate'] as num?)?.toDouble() ?? 0.0,
      monthlyContractValue:
          (json['monthlyContractValue'] as num?)?.toDouble() ?? 0.0,
      deductStopsFromWorkedTime:
          json['deductStopsFromWorkedTime'] as bool? ?? true,
      cabecalhoServico:
          (json['cabecalhoServico'] as String?)?.trim().isNotEmpty == true
              ? json['cabecalhoServico'] as String
              : 'JNS EXPRESS ⚫🩵',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.driverName == driverName &&
        other.vehicleInfo == vehicleInfo &&
        other.carPlate == carPlate &&
        other.defaultVehicleType == defaultVehicleType &&
        other.workPeriodStart == workPeriodStart &&
        other.workPeriodEnd == workPeriodEnd &&
        other.overtimeRuleType == overtimeRuleType &&
        other.overtimeStartTime == overtimeStartTime &&
        other.overtimeThresholdMinutes == overtimeThresholdMinutes &&
        other.overtimeHourlyRate == overtimeHourlyRate &&
        other.monthlyContractValue == monthlyContractValue &&
        other.deductStopsFromWorkedTime == deductStopsFromWorkedTime &&
        other.cabecalhoServico == cabecalhoServico;
  }

  @override
  int get hashCode => Object.hash(
        driverName,
        vehicleInfo,
        carPlate,
        defaultVehicleType,
        workPeriodStart,
        workPeriodEnd,
        overtimeRuleType,
        overtimeStartTime,
        overtimeThresholdMinutes,
        overtimeHourlyRate,
        monthlyContractValue,
        deductStopsFromWorkedTime,
        cabecalhoServico,
      );
}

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

  /// Indica se a jornada teve pelo menos um trecho de moto.
  bool get usouMoto =>
      vehicleType == VehicleType.moto ||
      stops.any((stop) => stop.switchedToVehicleType == VehicleType.moto);

  /// Indica se a jornada teve pelo menos um trecho de carro.
  bool get usouCarro =>
      vehicleType == VehicleType.carro ||
      stops.any((stop) => stop.switchedToVehicleType == VehicleType.carro);

  /// Indica se o motorista utilizou moto e carro na mesma jornada.
  bool get usouAmbosVeiculos => usouMoto && usouCarro;

  /// Descricao consolidada dos veiculos usados na jornada (sem duplicar).
  String get resumoVeiculos {
    final descricoes = <String>[];
    final vistos = <String>{};

    void adicionar(VehicleType tipo, String placa) {
      final placaLimpa = placa.trim().toUpperCase();
      final chave = '${tipo.name}|$placaLimpa';
      if (!vistos.add(chave)) return;
      descricoes.add(
        placaLimpa.isNotEmpty ? '${tipo.label} ($placaLimpa)' : tipo.label,
      );
    }

    adicionar(vehicleType, vehiclePlate);
    for (final stop in stops) {
      if (stop.switchedToVehicleType != null) {
        adicionar(
          stop.switchedToVehicleType!,
          stop.switchedToVehiclePlate ?? '',
        );
      }
    }

    return descricoes.join(' + ');
  }

  /// Analisa os trechos de moto da jornada para calcular KM total,
  /// KM inicial em aberto (caso haja trecho de moto ainda sem KM final)
  /// e o ultimo KM final de moto registrado.
  ({
    double? totalKmMoto,
    double? kmInicialMotoEmAberto,
    double? ultimoKmFinalMotoFechado,
  }) _analisarTrechosMoto() {
    var tipoAtual = vehicleType;
    double? kmInicioTrechoAtual = vehicleType.tracksKm ? startOdometerKm : null;
    double? kmInicioMotoEmAberto = kmInicioTrechoAtual;
    double? ultimoKmFinalMotoFechado;
    var totalKmMoto = 0.0;
    var temTrechoMotoFechado = false;

    for (final stop in stops) {
      if (stop.switchedToVehicleType != null) {
        if (tipoAtual.tracksKm) {
          final kmBase = kmInicioTrechoAtual ?? kmInicioMotoEmAberto;
          if (kmBase != null && stop.previousVehicleEndOdometerKm != null) {
            final diff = stop.previousVehicleEndOdometerKm! - kmBase;
            if (diff > 0) totalKmMoto += diff;
            temTrechoMotoFechado = true;
            ultimoKmFinalMotoFechado = stop.previousVehicleEndOdometerKm;
            kmInicioMotoEmAberto = null;
          }
          // Se trocou de moto para carro sem informar KM final da moto,
          // preserva kmInicioMotoEmAberto para nao zerar os KM da moto.
        }

        tipoAtual = stop.switchedToVehicleType!;
        if (tipoAtual.tracksKm) {
          if (stop.newVehicleStartOdometerKm != null) {
            kmInicioTrechoAtual = stop.newVehicleStartOdometerKm;
            kmInicioMotoEmAberto = stop.newVehicleStartOdometerKm;
          } else if (kmInicioMotoEmAberto != null) {
            kmInicioTrechoAtual = kmInicioMotoEmAberto;
          } else if (ultimoKmFinalMotoFechado != null) {
            kmInicioTrechoAtual = ultimoKmFinalMotoFechado;
            kmInicioMotoEmAberto = ultimoKmFinalMotoFechado;
          } else {
            kmInicioTrechoAtual = null;
          }
        } else {
          kmInicioTrechoAtual = null;
        }
      }
    }

    if (endOdometerKm != null) {
      final kmBaseFinal = tipoAtual.tracksKm
          ? (kmInicioTrechoAtual ?? kmInicioMotoEmAberto)
          : kmInicioMotoEmAberto;
      if (kmBaseFinal != null) {
        final diff = endOdometerKm! - kmBaseFinal;
        if (diff > 0) totalKmMoto += diff;
        temTrechoMotoFechado = true;
        ultimoKmFinalMotoFechado = endOdometerKm;
        kmInicioMotoEmAberto = null;
      }
    }

    final totalCalculado = temTrechoMotoFechado
        ? totalKmMoto
        : (usouMoto ? null : 0.0);

    return (
      totalKmMoto: totalCalculado,
      kmInicialMotoEmAberto: kmInicioMotoEmAberto,
      ultimoKmFinalMotoFechado: ultimoKmFinalMotoFechado,
    );
  }

  /// KM inicial de um trecho de moto que ainda nao teve KM final registrado.
  double? get kmInicialMotoEmAberto =>
      _analisarTrechosMoto().kmInicialMotoEmAberto;

  /// Ultimo KM final de moto fechado em alguma troca anterior.
  double? get ultimoKmFinalMotoFechado =>
      _analisarTrechosMoto().ultimoKmFinalMotoFechado;

  /// Start KM of the current active vehicle segment (for validation when finishing).
  double? get currentSegmentStartKm {
    if (currentVehicleType.tracksKm) {
      return kmInicialMotoEmAberto ?? ultimoKmFinalMotoFechado;
    }
    return kmInicialMotoEmAberto;
  }

  /// Calculates total KM traveled ONLY on motorcycle segments.
  /// Car segments never count toward KM.
  double? get distanceKm => _analisarTrechosMoto().totalKmMoto;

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

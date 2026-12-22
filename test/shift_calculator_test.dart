import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/shift_calculator.dart';

void main() {
  group('ShiftCalculator.calculateShift', () {
    const profile = UserProfile(
      driverName: 'Carlos',
      workPeriodStart: '08:00',
      workPeriodEnd: '17:00',
      overtimeRuleType: OvertimeRuleType.afterDuration,
      overtimeThresholdMinutes: 480, // 8h
      overtimeHourlyRate: 40.0,
      deductStopsFromWorkedTime: true,
    );

    test('calculates km, stops, worked time, overtime and pay accurately', () {
      final shift = WorkShift(
        id: 'shift-1',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 19, 30), // 11h30 total
        startOdometerKm: 10000,
        endOdometerKm: 10185.5,
        stops: [
          RouteStop(
            id: 'stop-1',
            startTime: DateTime(2026, 12, 7, 12, 0),
            endTime: DateTime(2026, 12, 7, 13, 0), // 1h
            reason: 'Almoço',
          ),
          RouteStop(
            id: 'stop-2',
            startTime: DateTime(2026, 12, 7, 16, 0),
            endTime: DateTime(2026, 12, 7, 16, 30), // 30min
            reason: 'Descarga',
          ),
        ],
      );

      final summary = ShiftCalculator.calculateShift(shift, profile);

      expect(summary.totalDuration, const Duration(hours: 11, minutes: 30));
      expect(summary.totalStopsDuration, const Duration(hours: 1, minutes: 30));
      expect(
        summary.deductedStopsDuration,
        const Duration(hours: 1, minutes: 30),
      );
      expect(summary.workedDuration, const Duration(hours: 10));
      expect(summary.overtimeDuration, const Duration(hours: 2));
      expect(summary.overtimePay, closeTo(80.0, 0.001));
      expect(summary.distanceKm, closeTo(185.5, 0.001));
      expect(summary.stopsCount, 2);
    });

    test('does not deduct stops when profile disables deduction', () {
      final noDeductProfile = profile.copyWith(deductStopsFromWorkedTime: false);
      final shift = WorkShift(
        id: 'shift-2',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 17, 0), // 9h total
        stops: [
          RouteStop(
            id: 'stop-1',
            startTime: DateTime(2026, 12, 7, 12, 0),
            endTime: DateTime(2026, 12, 7, 13, 0), // 1h
            reason: 'Espera',
          ),
        ],
      );

      final summary = ShiftCalculator.calculateShift(shift, noDeductProfile);

      expect(summary.totalStopsDuration, const Duration(hours: 1));
      expect(summary.deductedStopsDuration, Duration.zero);
      expect(summary.workedDuration, const Duration(hours: 9));
      expect(summary.overtimeDuration, const Duration(hours: 1));
      expect(summary.overtimePay, closeTo(40.0, 0.001));
    });

    test('returns zero overtime when worked duration is under threshold', () {
      final shift = WorkShift(
        id: 'shift-3',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 15, 0), // 7h
      );

      final summary = ShiftCalculator.calculateShift(shift, profile);

      expect(summary.workedDuration, const Duration(hours: 7));
      expect(summary.overtimeDuration, Duration.zero);
      expect(summary.overtimePay, 0.0);
    });

    test('supports ongoing shift and ongoing stop using reference now', () {
      final shift = WorkShift(
        id: 'shift-4',
        startTime: DateTime(2026, 12, 7, 8, 0),
        stops: [
          RouteStop(
            id: 'stop-1',
            startTime: DateTime(2026, 12, 7, 12, 0),
            reason: 'Almoço',
          ),
        ],
      );

      final summary = ShiftCalculator.calculateShift(
        shift,
        profile,
        now: DateTime(2026, 12, 7, 12, 45),
      );

      expect(summary.totalDuration, const Duration(hours: 4, minutes: 45));
      expect(summary.totalStopsDuration, const Duration(minutes: 45));
      expect(summary.workedDuration, const Duration(hours: 4));
      expect(summary.overtimeDuration, Duration.zero);
    });
  });

  group('ShiftCalculator.calculatePeriod', () {
    test('aggregates totals across multiple selected shifts', () {
      const profile = UserProfile(
        overtimeRuleType: OvertimeRuleType.afterDuration,
        overtimeThresholdMinutes: 480,
        overtimeHourlyRate: 30.0,
        monthlyContractValue: 4500.0,
        deductStopsFromWorkedTime: true,
      );

      final shifts = [
        WorkShift(
          id: 'd1',
          startTime: DateTime(2026, 12, 1, 8, 0),
          endTime: DateTime(2026, 12, 1, 18, 0), // 10h - 1h = 9h (1h extra)
          startOdometerKm: 1000,
          endOdometerKm: 1120,
          stops: [
            RouteStop(
              id: 's1',
              startTime: DateTime(2026, 12, 1, 12, 0),
              endTime: DateTime(2026, 12, 1, 13, 0),
            ),
          ],
        ),
        WorkShift(
          id: 'd2',
          startTime: DateTime(2026, 12, 2, 8, 0),
          endTime: DateTime(2026, 12, 2, 17, 30), // 9h30 - 0h = 9h30 (1h30 extra)
          startOdometerKm: 1120,
          endOdometerKm: 1200,
        ),
      ];

      final report = ShiftCalculator.calculatePeriod(shifts, profile);

      expect(report.totalDays, 2);
      expect(report.totalDistanceKm, closeTo(200.0, 0.001));
      expect(report.totalWorkedDuration, const Duration(hours: 18, minutes: 30));
      expect(report.totalStopsDuration, const Duration(hours: 1));
      expect(report.totalOvertimeDuration, const Duration(hours: 2, minutes: 30));
      expect(report.totalOvertimePay, closeTo(75.0, 0.001));
      expect(report.contractValue, closeTo(4500.0, 0.001));
      expect(report.grandTotalPay, closeTo(4575.0, 0.001));
      expect(report.totalStopsCount, 1);
    });

    test('car shifts do not count KM and vehicle switches count only moto KM',
        () {
      const profile = UserProfile();

      final carShift = WorkShift(
        id: 'car-1',
        startTime: DateTime(2026, 12, 3, 8, 0),
        endTime: DateTime(2026, 12, 3, 17, 0),
        vehicleType: VehicleType.carro,
        vehiclePlate: 'CAR1234',
        startOdometerKm: 1000,
        endOdometerKm: 1200,
      );

      expect(
        ShiftCalculator.calculateShift(carShift, profile).distanceKm,
        0.0,
      );

      final mixedShift = WorkShift(
        id: 'mix-1',
        startTime: DateTime(2026, 12, 4, 8, 0),
        endTime: DateTime(2026, 12, 4, 18, 0),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1111',
        startOdometerKm: 1000,
        endOdometerKm: 250,
        stops: [
          RouteStop(
            id: 's1',
            startTime: DateTime(2026, 12, 4, 10, 0),
            endTime: DateTime(2026, 12, 4, 10, 30),
            reason: 'Rolatel',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.carro,
            switchedToVehiclePlate: 'CAR2222',
            previousVehicleEndOdometerKm: 1080, // +80 km moto
          ),
          RouteStop(
            id: 's2',
            startTime: DateTime(2026, 12, 4, 14, 0),
            endTime: DateTime(2026, 12, 4, 14, 20),
            reason: 'Base',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.moto,
            switchedToVehiclePlate: 'MOT3333',
            newVehicleStartOdometerKm: 200, // +50 km until endOdometerKm 250
          ),
        ],
      );

      expect(
        ShiftCalculator.calculateShift(mixedShift, profile).distanceKm,
        closeTo(130.0, 0.001),
      );
    });

    test('preserva KM da moto ao trocar para carro e voltar para moto sem redigitar KM',
        () {
      const profile = UserProfile();

      final jornadaMistaSemKmNaTroca = WorkShift(
        id: 'mix-preservado-1',
        startTime: DateTime(2026, 12, 5, 8, 0),
        endTime: DateTime(2026, 12, 5, 17, 40),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1A23',
        startOdometerKm: 10000,
        endOdometerKm: 10120,
        stops: [
          RouteStop(
            id: 's1',
            startTime: DateTime(2026, 12, 5, 10, 0),
            endTime: DateTime(2026, 12, 5, 10, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.carro,
            switchedToVehiclePlate: 'CAR9B88',
          ),
          RouteStop(
            id: 's2',
            startTime: DateTime(2026, 12, 5, 14, 0),
            endTime: DateTime(2026, 12, 5, 14, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.moto,
            switchedToVehiclePlate: 'MOT1A23',
          ),
        ],
      );

      expect(jornadaMistaSemKmNaTroca.usouMoto, isTrue);
      expect(jornadaMistaSemKmNaTroca.usouCarro, isTrue);
      expect(jornadaMistaSemKmNaTroca.usouAmbosVeiculos, isTrue);
      expect(
        jornadaMistaSemKmNaTroca.resumoVeiculos,
        'Moto (MOT1A23) + Carro (CAR9B88)',
      );
      expect(
        ShiftCalculator.calculateShift(jornadaMistaSemKmNaTroca, profile)
            .distanceKm,
        closeTo(120.0, 0.001),
      );
    });

    test('contabiliza KM da moto mesmo encerrando a jornada de carro com trecho aberto',
        () {
      const profile = UserProfile();

      final jornadaEmAndamento = WorkShift(
        id: 'mix-encerrando-carro',
        startTime: DateTime(2026, 12, 6, 8, 0),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1A23',
        startOdometerKm: 20000,
        stops: [
          RouteStop(
            id: 's1',
            startTime: DateTime(2026, 12, 6, 13, 0),
            endTime: DateTime(2026, 12, 6, 13, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.carro,
            switchedToVehiclePlate: 'CAR9B88',
          ),
        ],
      );

      expect(jornadaEmAndamento.kmInicialMotoEmAberto, closeTo(20000.0, 0.001));

      final jornadaEncerrada = jornadaEmAndamento.copyWith(
        endTime: DateTime(2026, 12, 6, 17, 30),
        endOdometerKm: 20085,
      );

      expect(jornadaEncerrada.kmInicialMotoEmAberto, isNull);
      expect(
        ShiftCalculator.calculateShift(jornadaEncerrada, profile).distanceKm,
        closeTo(85.0, 0.001),
      );
    });

    test('continua contagem de KM ao voltar para mesma moto apos fechar trecho anterior',
        () {
      const profile = UserProfile();

      final jornada = WorkShift(
        id: 'mix-continua-moto',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 17, 0),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1A23',
        startOdometerKm: 1000,
        endOdometerKm: 1150,
        stops: [
          RouteStop(
            id: 's1',
            startTime: DateTime(2026, 12, 7, 11, 0),
            endTime: DateTime(2026, 12, 7, 11, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.carro,
            switchedToVehiclePlate: 'CAR9B88',
            previousVehicleEndOdometerKm: 1080, // +80 km
          ),
          RouteStop(
            id: 's2',
            startTime: DateTime(2026, 12, 7, 14, 0),
            endTime: DateTime(2026, 12, 7, 14, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.moto,
            switchedToVehiclePlate: 'MOT1A23',
            // sem newVehicleStartOdometerKm -> continua de 1080 ate 1150 (+70 km)
          ),
        ],
      );

      expect(
        ShiftCalculator.calculateShift(jornada, profile).distanceKm,
        closeTo(150.0, 0.001),
      );
    });

    test('afterTime calculates overtime starting from configured clock time',
        () {
      const profile = UserProfile(
        workPeriodStart: '08:00',
        workPeriodEnd: '18:00',
        overtimeRuleType: OvertimeRuleType.afterTime,
        overtimeStartTime: '18:15',
        overtimeHourlyRate: 40.0,
        deductStopsFromWorkedTime: true,
      );

      // Ended at 18:00 -> before 18:15 -> 0 overtime
      final noExtra = WorkShift(
        id: 'ot-0',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 18, 0),
      );
      expect(
        ShiftCalculator.calculateShift(noExtra, profile).overtimeDuration,
        Duration.zero,
      );

      // Ended at 19:45 -> 1h30 after 18:15 -> R$ 60,00
      // Company visit after 18:15 does not deduct; personal break does.
      final withExtra = WorkShift(
        id: 'ot-1',
        startTime: DateTime(2026, 12, 7, 8, 0),
        endTime: DateTime(2026, 12, 7, 19, 45),
        stops: [
          RouteStop(
            id: 's1',
            startTime: DateTime(2026, 12, 7, 18, 30),
            endTime: DateTime(2026, 12, 7, 19, 0),
            reason: 'Rolatel',
            deductFromWorkedTime: false,
          ),
        ],
      );
      final summary = ShiftCalculator.calculateShift(withExtra, profile);
      expect(summary.overtimeDuration, const Duration(hours: 1, minutes: 30));
      expect(summary.overtimePay, closeTo(60.0, 0.001));
    });
  });
}

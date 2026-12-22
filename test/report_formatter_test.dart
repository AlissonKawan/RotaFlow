import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/report_formatter.dart';
import 'package:rotaflow/services/shift_calculator.dart';

void main() {
  test('ReportFormatter formats WhatsApp report with contract, stops and overtime',
      () {
    const profile = UserProfile(
      driverName: 'Carlos',
      vehicleInfo: 'Fiorino ABC-1234',
      overtimeRuleType: OvertimeRuleType.afterDuration,
      overtimeThresholdMinutes: 480,
      overtimeHourlyRate: 40.0,
      monthlyContractValue: 4500.0,
      deductStopsFromWorkedTime: true,
    );

    final shifts = [
      WorkShift(
        id: 's1',
        startTime: DateTime(2026, 12, 5, 8, 0),
        endTime: DateTime(2026, 12, 5, 18, 0), // 10h worked -> 2h overtime
        startOdometerKm: 1000,
        endOdometerKm: 1150,
        stops: [
          RouteStop(
            id: 'st1',
            startTime: DateTime(2026, 12, 5, 9, 10),
            endTime: DateTime(2026, 12, 5, 10, 25),
            reason: 'Rolatel',
            deductFromWorkedTime: false,
          ),
        ],
      ),
    ];

    final report = ShiftCalculator.calculatePeriod(shifts, profile);
    final text = ReportFormatter.buildWhatsAppReport(
      report: report,
      profile: profile,
      monthDate: DateTime(2026, 12),
    );

    expect(text, contains('*RELATÓRIO MENSAL - DEZEMBRO/2026*'));
    expect(text, contains('Motorista: Carlos'));
    expect(text, contains('Veículo: Fiorino ABC-1234'));
    expect(text, contains('Rolatel: Chegada 09:10 | Saída 10:25'));
    expect(text, contains('KM percorridos: 150 km'));
    expect(text, contains('Horas extras: 2h 00min'));
    expect(text, contains('Contrato mensal: R\$\u00a04.500,00'));
    expect(text, contains('*TOTAL GERAL: R\$\u00a04.580,00*'));
  });

  test('ReportFormatter separa veiculos e contabiliza KM da moto em dia misto',
      () {
    const profile = UserProfile(
      driverName: 'Carlos',
      vehicleInfo: 'MOT1A23',
      carPlate: 'CAR9B88',
      monthlyContractValue: 4500.0,
    );

    final shifts = [
      WorkShift(
        id: 's-misto',
        startTime: DateTime(2026, 12, 8, 8, 0),
        endTime: DateTime(2026, 12, 8, 17, 30),
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1A23',
        startOdometerKm: 10000,
        endOdometerKm: 10120,
        stops: [
          RouteStop(
            id: 'st1',
            startTime: DateTime(2026, 12, 8, 11, 0),
            endTime: DateTime(2026, 12, 8, 11, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.carro,
            switchedToVehiclePlate: 'CAR9B88',
          ),
          RouteStop(
            id: 'st2',
            startTime: DateTime(2026, 12, 8, 14, 0),
            endTime: DateTime(2026, 12, 8, 14, 0),
            reason: 'Troca de veículo',
            deductFromWorkedTime: false,
            switchedToVehicleType: VehicleType.moto,
            switchedToVehiclePlate: 'MOT1A23',
          ),
        ],
      ),
    ];

    final report = ShiftCalculator.calculatePeriod(shifts, profile);
    final text = ReportFormatter.buildWhatsAppReport(
      report: report,
      profile: profile,
      monthDate: DateTime(2026, 12),
    );

    expect(text, contains('[Moto (MOT1A23) + Carro (CAR9B88)]: 120 km (moto)'));
    expect(text, contains('KM percorridos: 120 km'));
  });
}

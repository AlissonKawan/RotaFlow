import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/main.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Changing profile settings immediately updates Jornada, Histórico and Relatório',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    final now = DateTime.now();

    // Start with an initial profile and one 9h shift (100 km).
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        vehicleInfo: 'MOT1111',
        carPlate: 'CAR2222',
        defaultVehicleType: VehicleType.moto,
        workPeriodStart: '08:00',
        workPeriodEnd: '17:00',
        overtimeRuleType: OvertimeRuleType.afterDuration,
        overtimeThresholdMinutes: 480, // 8h -> 1h overtime
        overtimeHourlyRate: 40.0,
        monthlyContractValue: 4000.0,
      ),
    );
    await storage.upsertShift(
      WorkShift(
        id: 'shift-1',
        startTime: DateTime(now.year, now.month, 1, 8, 0),
        endTime: DateTime(now.year, now.month, 1, 17, 0), // 9h worked
        vehicleType: VehicleType.moto,
        vehiclePlate: 'MOT1111',
        startOdometerKm: 1000,
        endOdometerKm: 1100,
      ),
    );

    final appState = AppState(storage);
    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    // 1. Jornada reflects initial profile name, vehicle & shift period.
    expect(find.text('Olá, Carlos! Pronto para rodar?'), findsOneWidget);
    expect(find.textContaining('Moto • MOT1111'), findsOneWidget);
    expect(find.textContaining('08:00 às 17:00'), findsOneWidget);

    // 2. Relatório initially shows 4.000,00 + 40,00 = 4.040,00.
    await tester.tap(find.text('Relatório'));
    await tester.pumpAndSettle();
    expect(find.textContaining('4.040,00'), findsWidgets);

    // 3. Edit Profile: change name, moto plate, overtime threshold to 7h (2h extra),
    //    overtime rate to 50,00 and contract to 5.000,00.
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome do motorista'),
      'Roberto',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Placa da Moto'),
      'MOT9999',
    );

    final hoursField = find.widgetWithText(TextFormField, 'Horas');
    await tester.scrollUntilVisible(
      hoursField,
      200,
      scrollable: listScrollable,
    );
    await tester.enterText(hoursField, '7');

    final contractField =
        find.widgetWithText(TextFormField, 'Valor do contrato mensal');
    await tester.scrollUntilVisible(
      contractField,
      200,
      scrollable: listScrollable,
    );
    await tester.enterText(contractField, '5000,00');

    final rateField = find.widgetWithText(TextFormField, 'Valor da hora extra');
    await tester.scrollUntilVisible(rateField, 200, scrollable: listScrollable);
    await tester.enterText(rateField, '50,00');

    final saveBtn = find.text('Salvar configurações');
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // 4. Verify Jornada updated immediately.
    await tester.tap(find.text('Jornada'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Roberto! Pronto para rodar?'), findsOneWidget);
    expect(find.textContaining('Moto • MOT9999'), findsOneWidget);

    // 5. Verify Relatório recalculated immediately: 5.000 + (2h * 50) = 5.100,00.
    await tester.tap(find.text('Relatório'));
    await tester.pumpAndSettle();
    expect(find.textContaining('5.100,00'), findsWidgets);

    final reportList = find.byType(ListView).first;
    await tester.drag(reportList, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Motorista: Roberto'), findsOneWidget);
  });
}

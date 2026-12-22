import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/main.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('RotaFlow opens on Profile for first-time user and saves config',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    final appState = AppState(storage);

    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    expect(find.text('Perfil e Configurações'), findsOneWidget);

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    final contractField =
        find.widgetWithText(TextFormField, 'Valor do contrato mensal');
    await tester.scrollUntilVisible(
      contractField,
      200,
      scrollable: listScrollable,
    );
    await tester.enterText(contractField, '4500,00');

    final overtimeField =
        find.widgetWithText(TextFormField, 'Valor da hora extra');
    await tester.scrollUntilVisible(
      overtimeField,
      200,
      scrollable: listScrollable,
    );
    await tester.enterText(overtimeField, '35,00');

    await tester.scrollUntilVisible(
      find.text('Salvar configurações'),
      200,
      scrollable: listScrollable,
    );
    await tester.tap(find.text('Salvar configurações'));
    await tester.pumpAndSettle();

    expect(appState.profile.monthlyContractValue, closeTo(4500.0, 0.001));
    expect(appState.profile.overtimeHourlyRate, closeTo(35.0, 0.001));
    expect(
      find.text('Configurações do perfil salvas com sucesso!'),
      findsOneWidget,
    );
  });

  testWidgets('User can start and finish a shift and see it in History',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        vehicleInfo: 'MOT1A23',
        monthlyContractValue: 4500.0,
        overtimeHourlyRate: 35.0,
      ),
    );
    final appState = AppState(storage);

    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Carlos! Pronto para rodar?'), findsOneWidget);

    await tester.tap(find.text('Iniciar jornada agora'));
    await tester.pumpAndSettle();

    expect(find.text('Motorista: Carlos'), findsOneWidget);
    expect(find.text('Placa do perfil: MOT1A23'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Hodômetro inicial (moto)'),
      '10000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar'));
    await tester.pumpAndSettle();

    expect(find.text('EM ANDAMENTO'), findsOneWidget);
    expect(find.text('Moto • MOT1A23'), findsOneWidget);

    await tester.tap(find.text('Encerrar dia'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Hodômetro final da moto'),
      '10150',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Encerrar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Carlos! Pronto para rodar?'), findsOneWidget);

    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();

    expect(find.text('150 km'), findsOneWidget);

    // Starting a new shift must NOT prefill the previous shift's final KM.
    await tester.tap(find.text('Jornada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar jornada agora'));
    await tester.pumpAndSettle();

    final kmField = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Hodômetro inicial (moto)'),
    );
    expect(kmField.controller?.text, isEmpty);
  });

  testWidgets('Ongoing shift keeps calculating elapsed time after app reopen',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        monthlyContractValue: 4500.0,
        overtimeHourlyRate: 35.0,
      ),
    );
    final twoHoursAgo = DateTime.now().subtract(const Duration(hours: 2));
    await storage.upsertShift(
      WorkShift(
        id: 'shift-persisted',
        startTime: twoHoursAgo,
        startOdometerKm: 10000,
      ),
    );

    final reopenedAppState = AppState(storage);
    await tester.pumpWidget(RotaFlowApp(appState: reopenedAppState));
    await tester.pumpAndSettle();

    expect(find.text('EM ANDAMENTO'), findsOneWidget);
    expect(find.textContaining('02:00:'), findsOneWidget);
  });

  testWidgets('Report tab calculates contract + overtime and allows unchecking days',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        overtimeRuleType: OvertimeRuleType.afterDuration,
        overtimeThresholdMinutes: 480,
        monthlyContractValue: 4500.0,
        overtimeHourlyRate: 50.0,
      ),
    );
    final now = DateTime.now();
    await storage.upsertShift(
      WorkShift(
        id: 'd1',
        startTime: DateTime(now.year, now.month, 1, 8, 0),
        endTime: DateTime(now.year, now.month, 1, 18, 0), // 2h extra = R$ 100
        startOdometerKm: 1000,
        endOdometerKm: 1120,
      ),
    );
    await storage.upsertShift(
      WorkShift(
        id: 'd2',
        startTime: DateTime(now.year, now.month, 2, 8, 0),
        endTime: DateTime(now.year, now.month, 2, 17, 0), // 1h extra = R$ 50
        startOdometerKm: 1120,
        endOdometerKm: 1200,
      ),
    );

    final appState = AppState(storage);
    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Relatório'));
    await tester.pumpAndSettle();

    expect(find.textContaining('4.650,00'), findsWidgets);
    expect(find.text('200 km'), findsOneWidget);

    // Uncheck one day and confirm total updates immediately.
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Dias do mês (1/2)'), findsOneWidget);
  });

  testWidgets('Driver can mark arrival and departure at a company during shift',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        monthlyContractValue: 4500.0,
      ),
    );
    await storage.upsertShift(
      WorkShift(
        id: 'active-1',
        startTime: DateTime.now().subtract(const Duration(minutes: 30)),
      ),
    );

    final appState = AppState(storage);
    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marcar chegada em empresa'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Rolatel');
    await tester.tap(find.widgetWithText(FilledButton, 'Marcar chegada'));
    await tester.pumpAndSettle();

    expect(find.text('Na empresa: Rolatel'), findsOneWidget);

    await tester.tap(find.text('Marcar saída'));
    await tester.pumpAndSettle();

    expect(find.text('Na empresa: Rolatel'), findsNothing);
    await tester.scrollUntilVisible(find.text('Rolatel'), 200);
    expect(find.text('Rolatel'), findsOneWidget);
    expect(appState.activeShift?.stops.first.endTime, isNotNull);
  });

  testWidgets(
    'Trocar de moto para carro fora de parada preserva KM da moto ao encerrar',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorageService.create();
      await storage.saveProfile(
        const UserProfile(
          driverName: 'Carlos',
          vehicleInfo: 'MOT1A23',
          carPlate: 'CAR9B88',
          monthlyContractValue: 4500.0,
        ),
      );
      final appState = AppState(storage);

      await tester.pumpWidget(RotaFlowApp(appState: appState));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Iniciar jornada agora'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hodômetro inicial (moto)'),
        '10000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Iniciar'));
      await tester.pumpAndSettle();

      // Troca para carro sem informar KM final da moto ainda
      await tester.tap(find.text('Trocar veículo (Moto / Carro)'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar troca'));
      await tester.pumpAndSettle();

      expect(find.text('Carro • CAR9B88'), findsOneWidget);

      // Ao encerrar de carro, o app pede o KM final da moto aberta
      await tester.scrollUntilVisible(find.text('Encerrar dia'), 200);
      await tester.tap(find.text('Encerrar dia'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hodômetro final da moto'),
        '10095',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Encerrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Histórico'));
      await tester.pumpAndSettle();

      expect(find.text('Moto (MOT1A23) + Carro (CAR9B88)'), findsOneWidget);
      expect(find.text('95 km (moto)'), findsOneWidget);
    },
  );

  testWidgets('Aba Servico preenche automaticamente via texto colado e gera previa',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorageService.create();
    await storage.saveProfile(
      const UserProfile(
        driverName: 'Carlos',
        monthlyContractValue: 4500.0,
      ),
    );
    final appState = AppState(storage);

    await tester.pumpWidget(RotaFlowApp(appState: appState));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Serviço'));
    await tester.pumpAndSettle();

    expect(find.text('Divulgar Serviço'), findsOneWidget);

    await tester.tap(find.text('Colar ou digitar texto bruto'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).last,
      'Retira:\nALFA TESTE\nVolume: 2\nPeso: 3kg\nAv. Exemplo, 100 - Vila Prudente, São Paulo - SP\nEntrega:\nBETA TESTE\nR. Modelo, 200 - Lapa, São Paulo - SP',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Preencher'));
    await tester.pumpAndSettle();

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      find.text('Prévia para WhatsApp'),
      300,
      scrollable: listScrollable,
    );

    expect(
      find.textContaining('VILA PRUDENTE X LAPA'),
      findsWidgets,
    );
    expect(find.textContaining('*JNS EXPRESS ⚫🩵*'), findsOneWidget);
  });
}

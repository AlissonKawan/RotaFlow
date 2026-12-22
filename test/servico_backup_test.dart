import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/route_stop.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/vehicle_type.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:rotaflow/services/servico_backup.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ServicoBackup', () {
    late LocalStorageService armazenamento;
    late ServicoBackup servicoBackup;
    final dataFixa = DateTime(2026, 12, 21, 14, 0, 0);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      armazenamento = await LocalStorageService.create();
      servicoBackup = ServicoBackup(armazenamento, relogio: () => dataFixa);
    });

    test(
      'exporta e restaura perfil e jornadas com paradas em aparelho zerado',
      () async {
        const perfilOriginal = UserProfile(
          driverName: 'Carlos Teste',
          vehicleInfo: 'ABC-1234',
          carPlate: 'XYZ-9876',
          defaultVehicleType: VehicleType.moto,
          overtimeHourlyRate: 35.0,
          monthlyContractValue: 4500.0,
        );

        final jornadaOriginal = WorkShift(
          id: 'jornada-1',
          startTime: DateTime(2026, 12, 20, 8, 0),
          endTime: DateTime(2026, 12, 20, 18, 30),
          vehicleType: VehicleType.moto,
          vehiclePlate: 'ABC-1234',
          startOdometerKm: 10000,
          endOdometerKm: 10122,
          notes: 'Entrega normal',
          stops: [
            RouteStop(
              id: 'parada-1',
              startTime: DateTime(2026, 12, 20, 10, 15),
              endTime: DateTime(2026, 12, 20, 10, 45),
              reason: 'Rolamentos Alfa',
            ),
          ],
        );

        await armazenamento.saveProfile(perfilOriginal);
        await armazenamento.upsertShift(jornadaOriginal);

        final jsonBackup = servicoBackup.gerarBackupJson();
        final mapa = jsonDecode(jsonBackup) as Map<String, dynamic>;
        expect(mapa['versaoBackup'], ServicoBackup.versaoAtual);
        expect(mapa['geradoEm'], dataFixa.toIso8601String());

        // Simula um aparelho novo com armazenamento vazio
        SharedPreferences.setMockInitialValues({});
        final novoArmazenamento = await LocalStorageService.create();
        final novoAppState = AppState(novoArmazenamento);
        final novoServico = ServicoBackup(novoArmazenamento);

        expect(novoAppState.shifts, isEmpty);

        final resultado = await novoServico.restaurarBackupJson(jsonBackup);
        novoAppState.recarregarDoArmazenamento();

        expect(resultado.versaoBackup, 1);
        expect(resultado.geradoEm, dataFixa);
        expect(resultado.totalJornadas, 1);

        expect(novoAppState.profile, perfilOriginal);
        expect(novoAppState.shifts.length, 1);
        final restaurada = novoAppState.shifts.first;
        expect(restaurada.id, 'jornada-1');
        expect(restaurada.vehiclePlate, 'ABC-1234');
        expect(restaurada.distanceKm, 122);
        expect(restaurada.stops.length, 1);
        expect(restaurada.stops.first.reason, 'Rolamentos Alfa');
      },
    );

    test(
      'preserva dados existentes quando o backup esta invalido ou corrompido',
      () async {
        const perfilAtual = UserProfile(driverName: 'Motorista Atual');
        final jornadaAtual = WorkShift(
          id: 'jornada-atual',
          startTime: DateTime(2026, 12, 21, 8, 0),
          startOdometerKm: 500,
        );

        await armazenamento.saveProfile(perfilAtual);
        await armazenamento.upsertShift(jornadaAtual);

        // JSON malformado
        await expectLater(
          () => servicoBackup.restaurarBackupJson('{invalido'),
          throwsA(isA<ErroBackup>()),
        );

        // Versao futura
        final versaoFutura = jsonEncode({
          'versaoBackup': 99,
          'perfil': perfilAtual.toJson(),
          'jornadas': [],
        });
        await expectLater(
          () => servicoBackup.restaurarBackupJson(versaoFutura),
          throwsA(isA<ErroBackup>()),
        );

        // Jornada corrompida (sem id/startTime)
        final jornadaCorrompida = jsonEncode({
          'versaoBackup': 1,
          'perfil': perfilAtual.toJson(),
          'jornadas': [
            {'id': 123},
          ],
        });
        await expectLater(
          () => servicoBackup.restaurarBackupJson(jornadaCorrompida),
          throwsA(isA<ErroBackup>()),
        );

        // Garante que nada foi apagado ou sobrescrito
        expect(armazenamento.loadProfile(), perfilAtual);
        expect(armazenamento.loadShifts().length, 1);
        expect(armazenamento.loadShifts().first.id, 'jornada-atual');
      },
    );
  });
}

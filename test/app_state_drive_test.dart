import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:rotaflow/services/servico_backup.dart';
import 'package:rotaflow/services/servico_google_drive.dart';
import 'package:rotaflow/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeServicoGoogleDrive extends ServicoGoogleDrive {
  ContaGoogleDrive? contaSimulada;
  String? ultimoBackupEnviado;
  String? nomePdfEnviado;
  Uint8List? bytesPdfEnviados;
  bool simularErroRede = false;

  @override
  Future<ContaGoogleDrive?> restaurarSessaoSilenciosa() async {
    return contaSimulada;
  }

  @override
  Future<ContaGoogleDrive> conectarConta() async {
    if (simularErroRede) {
      throw const ErroGoogleDrive('Sem conexão');
    }
    contaSimulada = const ContaGoogleDrive(
      email: 'motorista@teste.com',
      nomeExibicao: 'Motorista Teste',
    );
    return contaSimulada!;
  }

  @override
  Future<void> desconectarConta() async {
    contaSimulada = null;
  }

  @override
  Future<void> enviarBackupJson(String jsonBackup) async {
    if (simularErroRede) {
      throw const ErroGoogleDrive('Sem conexão');
    }
    ultimoBackupEnviado = jsonBackup;
  }

  @override
  Future<String> baixarBackupJson() async {
    if (ultimoBackupEnviado == null) {
      throw const ErroGoogleDrive('Nenhum backup encontrado.');
    }
    return ultimoBackupEnviado!;
  }

  @override
  Future<void> enviarRelatorioPdf({
    required String nomeArquivo,
    required Uint8List bytesPdf,
  }) async {
    if (simularErroRede) {
      throw const ErroGoogleDrive('Sem conexão');
    }
    nomePdfEnviado = nomeArquivo;
    bytesPdfEnviados = bytesPdf;
  }
}

void main() {
  group('AppState integracao Google Drive', () {
    late LocalStorageService armazenamento;
    late _FakeServicoGoogleDrive fakeDrive;
    late AppState appState;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      armazenamento = await LocalStorageService.create();
      fakeDrive = _FakeServicoGoogleDrive();
      appState = AppState(armazenamento, driveService: fakeDrive);
    });

    test('conecta, sincroniza backup e restaura em aparelho novo', () async {
      await appState.saveProfile(const UserProfile(driverName: 'Pai Teste'));
      await appState.upsertShift(
        WorkShift(
          id: 's1',
          startTime: DateTime(2026, 12, 21, 8, 0),
          endTime: DateTime(2026, 12, 21, 18, 0),
          startOdometerKm: 1000,
          endOdometerKm: 1100,
        ),
      );
      expect(appState.syncPendente, isTrue);

      final conta = await appState.conectarGoogleDrive();
      expect(conta.email, 'motorista@teste.com');

      await appState.sincronizarBackupDrive();
      expect(appState.syncPendente, isFalse);
      expect(appState.ultimoSyncDrive, isNotNull);
      expect(fakeDrive.ultimoBackupEnviado, isNotNull);

      // Simula novo aparelho com armazenamento zerado usando o mesmo Drive
      SharedPreferences.setMockInitialValues({});
      final novoArmazenamento = await LocalStorageService.create();
      final novoAppState = AppState(novoArmazenamento, driveService: fakeDrive);
      expect(novoAppState.shifts, isEmpty);

      final ResultadoRestauracao resultado = await novoAppState
          .restaurarBackupDrive();
      expect(resultado.totalJornadas, 1);
      expect(novoAppState.profile.driverName, 'Pai Teste');
      expect(novoAppState.shifts.length, 1);
      expect(novoAppState.shifts.first.distanceKm, 100);
    });

    test(
      'mantem syncPendente quando falha sincronizacao automatica offline',
      () async {
        await appState.conectarGoogleDrive();
        fakeDrive.simularErroRede = true;

        await appState.upsertShift(
          WorkShift(
            id: 's2',
            startTime: DateTime(2026, 12, 21, 9, 0),
            endTime: DateTime(2026, 12, 21, 17, 0),
          ),
        );

        // Aguarda tentativa automatica em background concluir
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(appState.syncPendente, isTrue);
        expect(fakeDrive.ultimoBackupEnviado, isNull);
      },
    );
  });
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';
import 'package:rotaflow/services/servico_backup.dart';
import 'package:rotaflow/services/servico_google_drive.dart';

class AppState extends ChangeNotifier {
  AppState(this._storage, {ServicoGoogleDrive? driveService})
    : _profile = _storage.loadProfile(),
      _shifts = _storage.loadShifts(),
      _ultimoSyncDrive = _storage.loadLastDriveSync(),
      _syncPendente = _storage.loadPendingDriveSync(),
      _drive = driveService ?? ServicoGoogleDrive();

  final LocalStorageService _storage;
  final ServicoGoogleDrive _drive;

  UserProfile _profile;
  List<WorkShift> _shifts;
  ContaGoogleDrive? _contaDrive;
  DateTime? _ultimoSyncDrive;
  bool _syncPendente;
  bool _sincronizandoDrive = false;

  UserProfile get profile => _profile;
  List<WorkShift> get shifts => List.unmodifiable(_shifts);
  ContaGoogleDrive? get contaDrive => _contaDrive;
  DateTime? get ultimoSyncDrive => _ultimoSyncDrive;
  bool get syncPendente => _syncPendente;
  bool get sincronizandoDrive => _sincronizandoDrive;

  WorkShift? get activeShift {
    for (final shift in _shifts) {
      if (shift.isOngoing) return shift;
    }
    return null;
  }

  List<String> get recentCompanies {
    final seen = <String>{};
    final result = <String>[];
    for (final shift in _shifts) {
      for (final stop in shift.stops.reversed) {
        final name = stop.reason.trim();
        if (name.isEmpty) continue;
        final lower = name.toLowerCase();
        if (lower == 'almoço' || lower == 'pausa') continue;
        if (seen.add(lower)) {
          result.add(name);
          if (result.length >= 8) return result;
        }
      }
    }
    return result;
  }

  List<String> get recentPlates {
    final seen = <String>{};
    final result = <String>[];

    void addPlate(String raw) {
      final plate = raw.trim().toUpperCase();
      if (plate.isEmpty) return;
      if (seen.add(plate)) result.add(plate);
    }

    addPlate(_profile.vehicleInfo);
    addPlate(_profile.carPlate);
    for (final shift in _shifts) {
      addPlate(shift.vehiclePlate);
      for (final stop in shift.stops) {
        if (stop.switchedToVehiclePlate != null) {
          addPlate(stop.switchedToVehiclePlate!);
        }
      }
      if (result.length >= 6) break;
    }
    return result;
  }

  bool get isProfileConfigured =>
      _profile.monthlyContractValue > 0 ||
      _profile.overtimeHourlyRate > 0 ||
      _profile.driverName.trim().isNotEmpty ||
      _profile.vehicleInfo.trim().isNotEmpty ||
      _profile.carPlate.trim().isNotEmpty;

  Future<void> saveProfile(UserProfile updated) async {
    _profile = updated;
    await _storage.saveProfile(updated);
    _syncPendente = true;
    await _storage.savePendingDriveSync(true);
    notifyListeners();
  }

  Future<void> upsertShift(WorkShift shift) async {
    _shifts = await _storage.upsertShift(shift);
    _syncPendente = true;
    await _storage.savePendingDriveSync(true);
    notifyListeners();

    if (!shift.isOngoing && _contaDrive != null) {
      unawaited(tentarSincronizarAutomaticamente());
    }
  }

  Future<void> deleteShift(String shiftId) async {
    _shifts = await _storage.deleteShift(shiftId);
    _syncPendente = true;
    await _storage.savePendingDriveSync(true);
    notifyListeners();
  }

  /// Recarrega perfil e jornadas do armazenamento local (ex.: apos restauracao).
  void recarregarDoArmazenamento() {
    _profile = _storage.loadProfile();
    _shifts = _storage.loadShifts();
    notifyListeners();
  }

  /// Tenta restaurar sessao Google ja conectada sem interromper a abertura do app.
  Future<void> inicializarDriveSilenciosamente() async {
    final conta = await _drive.restaurarSessaoSilenciosa();
    if (conta != null) {
      _contaDrive = conta;
      notifyListeners();
    }
  }

  /// Conecta a conta Google do usuario e autoriza o acesso a pasta RotaFlow.
  Future<ContaGoogleDrive> conectarGoogleDrive() async {
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      final conta = await _drive.conectarConta();
      _contaDrive = conta;
      return conta;
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }

  /// Desconecta a conta Google deste aplicativo sem apagar dados locais.
  Future<void> desconectarGoogleDrive() async {
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      await _drive.desconectarConta();
      _contaDrive = null;
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }

  /// Gera o backup JSON atual e envia para RotaFlow/backup_rotaflow.json no Drive.
  Future<void> sincronizarBackupDrive() async {
    if (_sincronizandoDrive) return;
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      _contaDrive ??= await _drive.conectarConta();
      final jsonBackup = ServicoBackup(_storage).gerarBackupJson();
      await _drive.enviarBackupJson(jsonBackup);
      final agora = DateTime.now();
      _ultimoSyncDrive = agora;
      _syncPendente = false;
      await _storage.saveLastDriveSync(agora);
      await _storage.savePendingDriveSync(false);
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }

  /// Tenta sincronizar em segundo plano sem exibir erro caso esteja offline.
  Future<bool> tentarSincronizarAutomaticamente() async {
    if (_contaDrive == null || _sincronizandoDrive) return false;
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      final jsonBackup = ServicoBackup(_storage).gerarBackupJson();
      await _drive.enviarBackupJson(jsonBackup);
      final agora = DateTime.now();
      _ultimoSyncDrive = agora;
      _syncPendente = false;
      await _storage.saveLastDriveSync(agora);
      await _storage.savePendingDriveSync(false);
      return true;
    } catch (_) {
      return false;
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }

  /// Baixa backup_rotaflow.json do Drive e restaura perfil e jornadas localmente.
  Future<ResultadoRestauracao> restaurarBackupDrive() async {
    if (_sincronizandoDrive) {
      throw const ErroGoogleDrive('Aguarde a sincronização atual terminar.');
    }
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      _contaDrive ??= await _drive.conectarConta();
      final jsonBruto = await _drive.baixarBackupJson();
      final resultado = await ServicoBackup(
        _storage,
      ).restaurarBackupJson(jsonBruto);
      _profile = _storage.loadProfile();
      _shifts = _storage.loadShifts();
      _syncPendente = false;
      await _storage.savePendingDriveSync(false);
      return resultado;
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }

  /// Envia o PDF mensal para a pasta RotaFlow/Relatorios/ no Google Drive.
  Future<void> salvarPdfNoDrive({
    required String nomeArquivo,
    required Uint8List bytesPdf,
  }) async {
    if (_sincronizandoDrive) return;
    _sincronizandoDrive = true;
    notifyListeners();
    try {
      _contaDrive ??= await _drive.conectarConta();
      await _drive.enviarRelatorioPdf(
        nomeArquivo: nomeArquivo,
        bytesPdf: bytesPdf,
      );
    } finally {
      _sincronizandoDrive = false;
      notifyListeners();
    }
  }
}

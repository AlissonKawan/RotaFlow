import 'dart:convert';

import 'package:rotaflow/models/user_profile.dart';
import 'package:rotaflow/models/work_shift.dart';
import 'package:rotaflow/services/local_storage_service.dart';

/// Excecao lancada quando um arquivo de backup nao pode ser lido ou validado.
class ErroBackup implements Exception {
  const ErroBackup(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Resumo retornado apos validar ou restaurar um backup com sucesso.
class ResultadoRestauracao {
  const ResultadoRestauracao({
    required this.versaoBackup,
    required this.geradoEm,
    required this.totalJornadas,
  });

  final int versaoBackup;
  final DateTime? geradoEm;
  final int totalJornadas;
}

class _DadosBackupValidados {
  const _DadosBackupValidados({
    required this.versaoBackup,
    required this.geradoEm,
    required this.perfil,
    required this.jornadas,
  });

  final int versaoBackup;
  final DateTime? geradoEm;
  final UserProfile perfil;
  final List<WorkShift> jornadas;
}

/// Responsavel por empacotar e restaurar todos os dados locais em JSON versionado.
class ServicoBackup {
  ServicoBackup(this._armazenamento, {DateTime Function()? relogio})
    : _relogio = relogio ?? DateTime.now;

  static const int versaoAtual = 1;

  final LocalStorageService _armazenamento;
  final DateTime Function() _relogio;

  /// Gera uma string JSON contendo perfil e todas as jornadas salvas.
  String gerarBackupJson() {
    final perfil = _armazenamento.loadProfile();
    final jornadas = _armazenamento.loadShifts();

    final payload = <String, dynamic>{
      'versaoBackup': versaoAtual,
      'geradoEm': _relogio().toIso8601String(),
      'perfil': perfil.toJson(),
      'jornadas': jornadas.map((jornada) => jornada.toJson()).toList(),
    };

    return jsonEncode(payload);
  }

  /// Valida o JSON de backup sem alterar os dados locais atuais.
  ResultadoRestauracao validarBackupJson(String jsonBruto) {
    final dados = _analisarEValidar(jsonBruto);
    return ResultadoRestauracao(
      versaoBackup: dados.versaoBackup,
      geradoEm: dados.geradoEm,
      totalJornadas: dados.jornadas.length,
    );
  }

  /// Valida o JSON e substitui os dados locais somente se estiver integro.
  Future<ResultadoRestauracao> restaurarBackupJson(String jsonBruto) async {
    final dados = _analisarEValidar(jsonBruto);

    await _armazenamento.saveProfile(dados.perfil);
    await _armazenamento.saveShifts(dados.jornadas);

    return ResultadoRestauracao(
      versaoBackup: dados.versaoBackup,
      geradoEm: dados.geradoEm,
      totalJornadas: dados.jornadas.length,
    );
  }

  _DadosBackupValidados _analisarEValidar(String jsonBruto) {
    if (jsonBruto.trim().isEmpty) {
      throw const ErroBackup('O arquivo de backup está vazio.');
    }

    final dynamic decodificado;
    try {
      decodificado = jsonDecode(jsonBruto);
    } catch (_) {
      throw const ErroBackup(
        'Não foi possível ler o arquivo de backup. Formato inválido.',
      );
    }

    if (decodificado is! Map<String, dynamic>) {
      throw const ErroBackup('Estrutura do arquivo de backup inválida.');
    }

    final versaoBruta = decodificado['versaoBackup'];
    if (versaoBruta is! num) {
      throw const ErroBackup('Versão do backup ausente ou inválida.');
    }
    final versaoBackup = versaoBruta.toInt();
    if (versaoBackup <= 0) {
      throw const ErroBackup('Versão do backup inválida.');
    }
    if (versaoBackup > versaoAtual) {
      throw const ErroBackup(
        'Este backup foi criado em uma versão mais nova do RotaFlow. Atualize o aplicativo antes de restaurar.',
      );
    }

    final perfilBruto = decodificado['perfil'];
    if (perfilBruto is! Map<String, dynamic>) {
      throw const ErroBackup('Dados do perfil ausentes no backup.');
    }

    final jornadasBrutas = decodificado['jornadas'];
    if (jornadasBrutas is! List) {
      throw const ErroBackup('Lista de jornadas ausente no backup.');
    }

    final DateTime? geradoEm = decodificado['geradoEm'] is String
        ? DateTime.tryParse(decodificado['geradoEm'] as String)
        : null;

    try {
      final perfil = UserProfile.fromJson(perfilBruto);
      final jornadas = jornadasBrutas.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Jornada invalida');
        }
        return WorkShift.fromJson(item);
      }).toList();

      return _DadosBackupValidados(
        versaoBackup: versaoBackup,
        geradoEm: geradoEm,
        perfil: perfil,
        jornadas: jornadas,
      );
    } catch (_) {
      throw const ErroBackup(
        'O arquivo de backup contém registros corrompidos e não foi restaurado.',
      );
    }
  }
}

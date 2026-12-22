import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

/// Excecao amigavel para falhas de autenticacao ou envio ao Google Drive.
class ErroGoogleDrive implements Exception {
  const ErroGoogleDrive(this.mensagem);

  final String mensagem;

  @override
  String toString() => mensagem;
}

/// Dados resumidos da conta Google conectada no aplicativo.
class ContaGoogleDrive {
  const ContaGoogleDrive({required this.email, this.nomeExibicao});

  final String email;
  final String? nomeExibicao;
}

/// Responsavel por autenticar o usuario e gerenciar a pasta RotaFlow no Google Drive.
class ServicoGoogleDrive {
  ServicoGoogleDrive({GoogleSignIn? googleSignIn})
    : _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  static const List<String> escoposDrive = [drive.DriveApi.driveFileScope];
  static const String serverClientId =
      '228865461074-q6cdaopnq01l4s6db6l9abc2gqg64vnc.apps.googleusercontent.com';
  static const String nomePastaPrincipal = 'RotaFlow';
  static const String nomePastaRelatorios = 'Relatorios';
  static const String nomeArquivoBackup = 'backup_rotaflow.json';
  static const String _mimePasta = 'application/vnd.google-apps.folder';

  final GoogleSignIn _googleSignIn;
  bool _inicializado = false;
  GoogleSignInAccount? _contaAtual;

  ContaGoogleDrive? get contaAtual => _contaAtual == null
      ? null
      : ContaGoogleDrive(
          email: _contaAtual!.email,
          nomeExibicao: _contaAtual!.displayName,
        );

  /// Inicializa o plugin de login do Google uma unica vez.
  Future<void> inicializar() async {
    if (_inicializado) return;
    await _googleSignIn.initialize(serverClientId: serverClientId);
    _inicializado = true;
  }

  /// Tenta restaurar uma sessao ja autorizada sem abrir janela de login.
  Future<ContaGoogleDrive?> restaurarSessaoSilenciosa() async {
    await inicializar();
    try {
      final tentativa = _googleSignIn.attemptLightweightAuthentication();
      if (tentativa == null) return null;
      _contaAtual = await tentativa;
      return contaAtual;
    } catch (_) {
      return null;
    }
  }

  /// Abre o seletor de contas do Android e solicita permissao ao Google Drive.
  Future<ContaGoogleDrive> conectarConta() async {
    await inicializar();
    try {
      final conta = await _googleSignIn.authenticate(scopeHint: escoposDrive);
      await conta.authorizationClient.authorizeScopes(escoposDrive);
      _contaAtual = conta;
      return contaAtual!;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const ErroGoogleDrive('Login com o Google cancelado.');
      }
      throw ErroGoogleDrive(
        'Não foi possível conectar a conta Google (${e.code.name}).',
      );
    } on SocketException {
      throw const ErroGoogleDrive(
        'Sem conexão com a internet para conectar o Google Drive.',
      );
    } catch (_) {
      throw const ErroGoogleDrive(
        'Não foi possível conectar sua conta Google. Tente novamente.',
      );
    }
  }

  /// Desconecta a conta Google atual deste aplicativo.
  Future<void> desconectarConta() async {
    await inicializar();
    try {
      await _googleSignIn.disconnect();
    } catch (_) {
      await _googleSignIn.signOut();
    } finally {
      _contaAtual = null;
    }
  }

  /// Envia ou atualiza o arquivo backup_rotaflow.json dentro de RotaFlow/.
  Future<void> enviarBackupJson(String jsonBackup) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonBackup));
    await _executarComDrive((api) async {
      final pastaPrincipalId = await _garantirPasta(
        api,
        nome: nomePastaPrincipal,
      );
      await _enviarOuAtualizarArquivo(
        api,
        nomeArquivo: nomeArquivoBackup,
        pastaPaiId: pastaPrincipalId,
        mimeType: 'application/json',
        bytes: bytes,
      );
    });
  }

  /// Baixa o conteudo do backup_rotaflow.json salvo em RotaFlow/.
  Future<String> baixarBackupJson() async {
    return _executarComDrive((api) async {
      final pastaPrincipalId = await _buscarPastaId(
        api,
        nome: nomePastaPrincipal,
      );
      if (pastaPrincipalId == null) {
        throw const ErroGoogleDrive(
          'Nenhum backup encontrado. A pasta RotaFlow ainda não existe no seu Google Drive.',
        );
      }

      final arquivoId = await _buscarArquivoId(
        api,
        nome: nomeArquivoBackup,
        pastaPaiId: pastaPrincipalId,
      );
      if (arquivoId == null) {
        throw const ErroGoogleDrive(
          'Arquivo backup_rotaflow.json não encontrado na pasta RotaFlow do Google Drive.',
        );
      }

      final resposta = await api.files.get(
        arquivoId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );
      if (resposta is! drive.Media) {
        throw const ErroGoogleDrive(
          'Não foi possível baixar o arquivo de backup do Google Drive.',
        );
      }

      final chunks = <int>[];
      await for (final parte in resposta.stream) {
        chunks.addAll(parte);
      }
      return utf8.decode(chunks);
    });
  }

  /// Envia ou atualiza o PDF mensal em RotaFlow/Relatorios/.
  Future<void> enviarRelatorioPdf({
    required String nomeArquivo,
    required Uint8List bytesPdf,
  }) async {
    await _executarComDrive((api) async {
      final pastaPrincipalId = await _garantirPasta(
        api,
        nome: nomePastaPrincipal,
      );
      final pastaRelatoriosId = await _garantirPasta(
        api,
        nome: nomePastaRelatorios,
        pastaPaiId: pastaPrincipalId,
      );
      await _enviarOuAtualizarArquivo(
        api,
        nomeArquivo: nomeArquivo,
        pastaPaiId: pastaRelatoriosId,
        mimeType: 'application/pdf',
        bytes: bytesPdf,
      );
    });
  }

  Future<T> _executarComDrive<T>(
    Future<T> Function(drive.DriveApi api) acao,
  ) async {
    await inicializar();

    if (_contaAtual == null) {
      await restaurarSessaoSilenciosa();
    }
    var conta = _contaAtual;
    if (conta == null) {
      throw const ErroGoogleDrive(
        'Conecte sua conta Google antes de sincronizar com o Drive.',
      );
    }

    http.Client? client;
    try {
      var auth = await conta.authorizationClient.authorizationForScopes(
        escoposDrive,
      );
      auth ??= await conta.authorizationClient.authorizeScopes(escoposDrive);
      client = auth.authClient(scopes: escoposDrive);
      final api = drive.DriveApi(client);
      return await acao(api);
    } on ErroGoogleDrive {
      rethrow;
    } on SocketException {
      throw const ErroGoogleDrive(
        'Sem conexão com a internet. Os dados locais continuam salvos com segurança.',
      );
    } on TimeoutException {
      throw const ErroGoogleDrive(
        'Tempo esgotado ao comunicar com o Google Drive. Tente novamente.',
      );
    } on http.ClientException catch (e, stackTrace) {
      debugPrint('Erro HTTP Google Drive: $e\n$stackTrace');
      throw ErroGoogleDrive(
        'Falha de rede ao comunicar com o Google Drive: ${e.message}',
      );
    } on drive.DetailedApiRequestError catch (e, stackTrace) {
      debugPrint(
        'Erro API Google Drive (${e.status}): ${e.message}\n$stackTrace',
      );
      final mensagemApi = e.message ?? '';
      if (e.status == 401) {
        throw const ErroGoogleDrive(
          'Sessão do Google expirada (401). Desconecte e conecte sua conta novamente.',
        );
      }
      if (e.status == 403 &&
          (mensagemApi.contains('has not been used') ||
              mensagemApi.contains('is disabled'))) {
        throw const ErroGoogleDrive(
          'A Google Drive API não está ativada no projeto do Google Cloud (erro 403).',
        );
      }
      throw ErroGoogleDrive(
        'Erro do Google Drive (${e.status ?? 'API'}): '
        '${mensagemApi.isNotEmpty ? mensagemApi : 'tente novamente.'}',
      );
    } on GoogleSignInException catch (e, stackTrace) {
      debugPrint('Erro GoogleSignIn (${e.code.name}): $e\n$stackTrace');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const ErroGoogleDrive('Autorização do Google Drive cancelada.');
      }
      throw ErroGoogleDrive(
        'Sessão do Google expirada (${e.code.name}). Desconecte e conecte sua conta novamente.',
      );
    } catch (e, stackTrace) {
      debugPrint('Erro inesperado Google Drive ($e)\n$stackTrace');
      throw ErroGoogleDrive(
        'Erro ao comunicar com o Google Drive (${e.runtimeType}): $e',
      );
    } finally {
      client?.close();
    }
  }

  Future<String> _garantirPasta(
    drive.DriveApi api, {
    required String nome,
    String? pastaPaiId,
  }) async {
    final existente = await _buscarPastaId(
      api,
      nome: nome,
      pastaPaiId: pastaPaiId,
    );
    if (existente != null) return existente;

    final metadados = drive.File()
      ..name = nome
      ..mimeType = _mimePasta
      ..parents = pastaPaiId == null ? null : [pastaPaiId];

    final criada = await api.files.create(metadados, $fields: 'id');
    final id = criada.id;
    if (id == null || id.isEmpty) {
      throw ErroGoogleDrive('Não foi possível criar a pasta $nome no Drive.');
    }
    return id;
  }

  Future<String?> _buscarPastaId(
    drive.DriveApi api, {
    required String nome,
    String? pastaPaiId,
  }) async {
    final filtroPai = pastaPaiId == null
        ? "'root' in parents"
        : "'${_escaparQuery(pastaPaiId)}' in parents";
    final query =
        "name = '${_escaparQuery(nome)}' and mimeType = '$_mimePasta' and $filtroPai and trashed = false";

    final lista = await api.files.list(
      q: query,
      spaces: 'drive',
      pageSize: 1,
      $fields: 'files(id, name)',
    );
    final arquivos = lista.files;
    if (arquivos == null || arquivos.isEmpty) return null;
    return arquivos.first.id;
  }

  Future<String?> _buscarArquivoId(
    drive.DriveApi api, {
    required String nome,
    required String pastaPaiId,
  }) async {
    final query =
        "name = '${_escaparQuery(nome)}' and '${_escaparQuery(pastaPaiId)}' in parents and mimeType != '$_mimePasta' and trashed = false";

    final lista = await api.files.list(
      q: query,
      spaces: 'drive',
      pageSize: 1,
      $fields: 'files(id, name)',
    );
    final arquivos = lista.files;
    if (arquivos == null || arquivos.isEmpty) return null;
    return arquivos.first.id;
  }

  Future<void> _enviarOuAtualizarArquivo(
    drive.DriveApi api, {
    required String nomeArquivo,
    required String pastaPaiId,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final media = drive.Media(
      Stream<List<int>>.value(bytes),
      bytes.length,
      contentType: mimeType,
    );

    final existenteId = await _buscarArquivoId(
      api,
      nome: nomeArquivo,
      pastaPaiId: pastaPaiId,
    );

    if (existenteId != null) {
      final metadadosAtualizacao = drive.File()..name = nomeArquivo;
      await api.files.update(
        metadadosAtualizacao,
        existenteId,
        uploadMedia: media,
        $fields: 'id',
      );
      return;
    }

    final metadadosCriacao = drive.File()
      ..name = nomeArquivo
      ..mimeType = mimeType
      ..parents = [pastaPaiId];

    await api.files.create(metadadosCriacao, uploadMedia: media, $fields: 'id');
  }

  String _escaparQuery(String valor) =>
      valor.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
}

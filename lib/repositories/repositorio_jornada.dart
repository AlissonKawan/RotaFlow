import 'package:sqflite/sqflite.dart';

import '../database/banco_dados.dart';
import '../models/jornada.dart';
import '../models/trecho_veiculo.dart';

/// Repositorio responsavel pela persistencia de jornadas e seus trechos de veiculo.
class RepositorioJornada {
  final BancoDados _bancoDados;

  RepositorioJornada({BancoDados? bancoDados})
    : _bancoDados = bancoDados ?? BancoDados.instancia;

  /// Retorna a jornada em aberto (`fim` nulo), ou null se nao houver nenhuma.
  Future<Jornada?> buscarJornadaAtiva() async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'jornadas',
      where: 'fim IS NULL',
      limit: 1,
    );

    if (registros.isEmpty) {
      return null;
    }

    return Jornada.deMapa(registros.first);
  }

  /// Retorna o trecho de veiculo em aberto na jornada, ou null se nao houver.
  Future<TrechoVeiculo?> buscarTrechoAtivo(int jornadaId) async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'trechos_veiculo',
      where: 'jornada_id = ? AND fim IS NULL',
      whereArgs: [jornadaId],
      limit: 1,
    );

    if (registros.isEmpty) {
      return null;
    }

    return TrechoVeiculo.deMapa(registros.first);
  }

  /// Lista todos os trechos de uma jornada em ordem cronologica.
  Future<List<TrechoVeiculo>> listarTrechosPorJornada(int jornadaId) async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'trechos_veiculo',
      where: 'jornada_id = ?',
      whereArgs: [jornadaId],
      orderBy: 'inicio ASC, id ASC',
    );

    return registros.map(TrechoVeiculo.deMapa).toList();
  }

  /// Verifica se existe alguma visita ainda aberta (`saida` nula) na jornada.
  Future<bool> possuiVisitaAberta(int jornadaId) async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'visitas',
      columns: ['id'],
      where: 'jornada_id = ? AND saida IS NULL',
      whereArgs: [jornadaId],
      limit: 1,
    );

    return registros.isNotEmpty;
  }

  /// Cria uma nova jornada e seu primeiro trecho de veiculo em transacao unica.
  Future<Jornada> iniciarJornadaComTrecho({
    required DateTime inicio,
    required int veiculoId,
    int? kmInicial,
  }) async {
    final Database db = await _bancoDados.obterBanco();
    return db.transaction((txn) async {
      final Jornada novaJornada = Jornada(inicio: inicio);
      final int jornadaId = await txn.insert(
        'jornadas',
        novaJornada.paraMapa(),
      );

      final TrechoVeiculo primeiroTrecho = TrechoVeiculo(
        jornadaId: jornadaId,
        veiculoId: veiculoId,
        inicio: inicio,
        kmInicial: kmInicial,
      );
      await txn.insert('trechos_veiculo', primeiroTrecho.paraMapa());

      return Jornada(id: jornadaId, inicio: inicio);
    });
  }

  /// Encerra o trecho atual e inicia um novo trecho para o veiculo trocado.
  Future<void> trocarVeiculoNaJornada({
    required int trechoAtualId,
    required int jornadaId,
    required int novoVeiculoId,
    required DateTime momentoTroca,
    int? kmFinalAtual,
    int? kmInicialNovo,
  }) async {
    final Database db = await _bancoDados.obterBanco();
    await db.transaction((txn) async {
      await txn.update(
        'trechos_veiculo',
        {'fim': momentoTroca.millisecondsSinceEpoch, 'km_final': kmFinalAtual},
        where: 'id = ?',
        whereArgs: [trechoAtualId],
      );

      final TrechoVeiculo novoTrecho = TrechoVeiculo(
        jornadaId: jornadaId,
        veiculoId: novoVeiculoId,
        inicio: momentoTroca,
        kmInicial: kmInicialNovo,
      );
      await txn.insert('trechos_veiculo', novoTrecho.paraMapa());
    });
  }

  /// Finaliza o trecho ativo (se houver) e encerra a jornada em transacao unica.
  Future<void> finalizarJornadaETrecho({
    required int jornadaId,
    int? trechoAtualId,
    required DateTime fim,
    int? kmFinal,
  }) async {
    final Database db = await _bancoDados.obterBanco();
    await db.transaction((txn) async {
      if (trechoAtualId != null) {
        await txn.update(
          'trechos_veiculo',
          {'fim': fim.millisecondsSinceEpoch, 'km_final': kmFinal},
          where: 'id = ?',
          whereArgs: [trechoAtualId],
        );
      }

      await txn.update(
        'jornadas',
        {'fim': fim.millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [jornadaId],
      );
    });
  }
}

import 'package:sqflite/sqflite.dart';

import '../database/banco_dados.dart';
import '../models/veiculo.dart';

/// Repositorio responsavel pela persistencia e consulta de veiculos no SQLite.
class RepositorioVeiculo {
  final BancoDados _bancoDados;

  RepositorioVeiculo({BancoDados? bancoDados})
    : _bancoDados = bancoDados ?? BancoDados.instancia;

  /// Insere um novo veiculo na tabela `veiculos` e retorna o id gerado.
  Future<int> inserir(Veiculo veiculo) async {
    final Database db = await _bancoDados.obterBanco();
    return db.insert('veiculos', veiculo.paraMapa());
  }

  /// Busca um veiculo pelo seu identificador unico, ou retorna null se nao existir.
  Future<Veiculo?> buscarPorId(int id) async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'veiculos',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (registros.isEmpty) {
      return null;
    }

    return Veiculo.deMapa(registros.first);
  }

  /// Lista todos os veiculos cadastrados em ordem de cadastro.
  Future<List<Veiculo>> listarTodos() async {
    final Database db = await _bancoDados.obterBanco();
    final List<Map<String, dynamic>> registros = await db.query(
      'veiculos',
      orderBy: 'id ASC',
    );

    return registros.map(Veiculo.deMapa).toList();
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'models/jornada.dart';
import 'models/trecho_veiculo.dart';
import 'models/veiculo.dart';
import 'repositories/repositorio_jornada.dart';
import 'repositories/repositorio_veiculo.dart';
import 'screens/tela_principal.dart';
import 'services/servico_jornada.dart';

void main() {
  // No navegador o sqflite nao e suportado; usa memoria apenas para testes visuais.
  final RepositorioVeiculo? repoVeiculoWeb = kIsWeb
      ? _RepositorioVeiculoMemoriaWeb()
      : null;
  final RepositorioJornada? repoJornadaWeb = kIsWeb
      ? _RepositorioJornadaMemoriaWeb()
      : null;
  final ServicoJornada? servicoJornadaWeb = kIsWeb
      ? ServicoJornada(
          repositorioJornada: repoJornadaWeb,
          repositorioVeiculo: repoVeiculoWeb,
        )
      : null;

  runApp(
    AplicativoRotaFlow(
      repositorioVeiculo: repoVeiculoWeb,
      repositorioJornada: repoJornadaWeb,
      servicoJornada: servicoJornadaWeb,
    ),
  );
}

/// Widget raiz do aplicativo RotaFlow.
class AplicativoRotaFlow extends StatelessWidget {
  final RepositorioVeiculo? repositorioVeiculo;
  final RepositorioJornada? repositorioJornada;
  final ServicoJornada? servicoJornada;

  const AplicativoRotaFlow({
    super.key,
    this.repositorioVeiculo,
    this.repositorioJornada,
    this.servicoJornada,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RotaFlow',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: TelaPrincipal(
        repositorioVeiculo: repositorioVeiculo,
        repositorioJornada: repositorioJornada,
        servicoJornada: servicoJornada,
      ),
    );
  }
}

/// Repositorio temporario em memoria para permitir execucao de veiculos no navegador.
class _RepositorioVeiculoMemoriaWeb extends RepositorioVeiculo {
  final List<Veiculo> _itens = [];
  int _proximoId = 1;

  @override
  Future<int> inserir(Veiculo veiculo) async {
    final int id = _proximoId++;
    _itens.add(
      Veiculo(
        id: id,
        placa: veiculo.placa,
        tipo: veiculo.tipo,
        apelido: veiculo.apelido,
      ),
    );
    return id;
  }

  @override
  Future<Veiculo?> buscarPorId(int id) async {
    for (final Veiculo veiculo in _itens) {
      if (veiculo.id == id) {
        return veiculo;
      }
    }
    return null;
  }

  @override
  Future<List<Veiculo>> listarTodos() async {
    return List<Veiculo>.unmodifiable(_itens);
  }
}

/// Repositorio temporario em memoria para permitir execucao de jornadas no navegador.
class _RepositorioJornadaMemoriaWeb extends RepositorioJornada {
  final List<Jornada> _jornadas = [];
  final List<TrechoVeiculo> _trechos = [];
  int _proximoJornadaId = 1;
  int _proximoTrechoId = 1;

  @override
  Future<Jornada?> buscarJornadaAtiva() async {
    for (final Jornada jornada in _jornadas) {
      if (jornada.estaAtiva) {
        return jornada;
      }
    }
    return null;
  }

  @override
  Future<TrechoVeiculo?> buscarTrechoAtivo(int jornadaId) async {
    for (final TrechoVeiculo trecho in _trechos) {
      if (trecho.jornadaId == jornadaId && trecho.estaAtivo) {
        return trecho;
      }
    }
    return null;
  }

  @override
  Future<List<TrechoVeiculo>> listarTrechosPorJornada(int jornadaId) async {
    return _trechos.where((t) => t.jornadaId == jornadaId).toList();
  }

  @override
  Future<bool> possuiVisitaAberta(int jornadaId) async => false;

  @override
  Future<Jornada> iniciarJornadaComTrecho({
    required DateTime inicio,
    required int veiculoId,
    int? kmInicial,
  }) async {
    final int jornadaId = _proximoJornadaId++;
    final Jornada jornada = Jornada(id: jornadaId, inicio: inicio);
    _jornadas.add(jornada);

    _trechos.add(
      TrechoVeiculo(
        id: _proximoTrechoId++,
        jornadaId: jornadaId,
        veiculoId: veiculoId,
        inicio: inicio,
        kmInicial: kmInicial,
      ),
    );
    return jornada;
  }

  @override
  Future<void> trocarVeiculoNaJornada({
    required int trechoAtualId,
    required int jornadaId,
    required int novoVeiculoId,
    required DateTime momentoTroca,
    int? kmFinalAtual,
    int? kmInicialNovo,
  }) async {
    final int indice = _trechos.indexWhere((t) => t.id == trechoAtualId);
    final TrechoVeiculo atual = _trechos[indice];
    _trechos[indice] = TrechoVeiculo(
      id: atual.id,
      jornadaId: atual.jornadaId,
      veiculoId: atual.veiculoId,
      inicio: atual.inicio,
      fim: momentoTroca,
      kmInicial: atual.kmInicial,
      kmFinal: kmFinalAtual,
    );

    _trechos.add(
      TrechoVeiculo(
        id: _proximoTrechoId++,
        jornadaId: jornadaId,
        veiculoId: novoVeiculoId,
        inicio: momentoTroca,
        kmInicial: kmInicialNovo,
      ),
    );
  }

  @override
  Future<void> finalizarJornadaETrecho({
    required int jornadaId,
    int? trechoAtualId,
    required DateTime fim,
    int? kmFinal,
  }) async {
    if (trechoAtualId != null) {
      final int indiceTrecho = _trechos.indexWhere(
        (t) => t.id == trechoAtualId,
      );
      final TrechoVeiculo atual = _trechos[indiceTrecho];
      _trechos[indiceTrecho] = TrechoVeiculo(
        id: atual.id,
        jornadaId: atual.jornadaId,
        veiculoId: atual.veiculoId,
        inicio: atual.inicio,
        fim: fim,
        kmInicial: atual.kmInicial,
        kmFinal: kmFinal,
      );
    }

    final int indiceJornada = _jornadas.indexWhere((j) => j.id == jornadaId);
    final Jornada jornada = _jornadas[indiceJornada];
    _jornadas[indiceJornada] = Jornada(
      id: jornada.id,
      inicio: jornada.inicio,
      fim: fim,
    );
  }
}

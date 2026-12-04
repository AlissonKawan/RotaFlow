import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/main.dart';
import 'package:rotaflow/models/jornada.dart';
import 'package:rotaflow/models/trecho_veiculo.dart';
import 'package:rotaflow/models/veiculo.dart';
import 'package:rotaflow/repositories/repositorio_jornada.dart';
import 'package:rotaflow/repositories/repositorio_veiculo.dart';
import 'package:rotaflow/services/servico_jornada.dart';

class _RepositorioVeiculoEmMemoria extends RepositorioVeiculo {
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

class _RepositorioJornadaEmMemoria extends RepositorioJornada {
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
  }) async {}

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

void main() {
  testWidgets('Cadastra veiculo, inicia e finaliza jornada na interface', (
    WidgetTester tester,
  ) async {
    final _RepositorioVeiculoEmMemoria repoVeiculo =
        _RepositorioVeiculoEmMemoria();
    final _RepositorioJornadaEmMemoria repoJornada =
        _RepositorioJornadaEmMemoria();
    final ServicoJornada servicoJornada = ServicoJornada(
      repositorioJornada: repoJornada,
      repositorioVeiculo: repoVeiculo,
      relogio: () => DateTime(2026, 12, 4, 8, 0),
    );

    await tester.pumpWidget(
      AplicativoRotaFlow(
        repositorioVeiculo: repoVeiculo,
        repositorioJornada: repoJornada,
        servicoJornada: servicoJornada,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Nenhum veículo cadastrado'), findsOneWidget);

    await tester.tap(find.text('Veículos'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Placa do veículo'),
      'abc1d23',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Apelido (opcional)'),
      'Moto do José',
    );
    await tester.tap(find.text('Salvar veículo'));
    await tester.pumpAndSettle();

    expect(find.text('Moto do José'), findsOneWidget);
    expect(find.text('ABC1D23 • Moto'), findsOneWidget);

    await tester.tap(find.text('Jornada'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'KM inicial (hodômetro da moto)'),
      '10000',
    );
    await tester.tap(find.text('Iniciar jornada'));
    await tester.pumpAndSettle();

    expect(find.text('Jornada em andamento'), findsOneWidget);
    expect(find.text('KM inicial do trecho: 10000'), findsOneWidget);

    await tester.tap(find.text('Finalizar jornada'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'KM final de Moto do José (ABC1D23)'),
      '10050',
    );
    await tester.tap(find.text('Finalizar'));
    await tester.pumpAndSettle();

    expect(find.text('Jornada em andamento'), findsNothing);
    expect(find.text('Iniciar jornada'), findsOneWidget);
  });
}

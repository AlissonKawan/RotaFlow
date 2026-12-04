import 'package:flutter_test/flutter_test.dart';
import 'package:rotaflow/models/jornada.dart';
import 'package:rotaflow/models/trecho_veiculo.dart';
import 'package:rotaflow/models/veiculo.dart';
import 'package:rotaflow/repositories/repositorio_jornada.dart';
import 'package:rotaflow/repositories/repositorio_veiculo.dart';
import 'package:rotaflow/services/servico_jornada.dart';

class _RepositorioVeiculoFake extends RepositorioVeiculo {
  final Map<int, Veiculo> _itens = {};

  void adicionar(Veiculo veiculo) {
    _itens[veiculo.id!] = veiculo;
  }

  @override
  Future<Veiculo?> buscarPorId(int id) async => _itens[id];

  @override
  Future<List<Veiculo>> listarTodos() async => _itens.values.toList();
}

class _RepositorioJornadaFake extends RepositorioJornada {
  final List<Jornada> _jornadas = [];
  final List<TrechoVeiculo> _trechos = [];
  int _proximoJornadaId = 1;
  int _proximoTrechoId = 1;
  bool visitaAberta = false;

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
  Future<bool> possuiVisitaAberta(int jornadaId) async => visitaAberta;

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

void main() {
  late _RepositorioVeiculoFake repoVeiculo;
  late _RepositorioJornadaFake repoJornada;
  late DateTime agora;
  late ServicoJornada servico;
  late Veiculo moto;
  late Veiculo carro;

  setUp(() {
    repoVeiculo = _RepositorioVeiculoFake();
    repoJornada = _RepositorioJornadaFake();
    agora = DateTime(2026, 12, 4, 8, 0);
    servico = ServicoJornada(
      repositorioJornada: repoJornada,
      repositorioVeiculo: repoVeiculo,
      relogio: () => agora,
    );

    moto = Veiculo(
      id: 1,
      placa: 'ABC1D23',
      tipo: TipoVeiculo.moto,
      apelido: 'Moto do Jose',
    );
    carro = Veiculo(
      id: 2,
      placa: 'XYZ9K88',
      tipo: TipoVeiculo.carro,
      apelido: 'Carro entrega',
    );
    repoVeiculo.adicionar(moto);
    repoVeiculo.adicionar(carro);
  });

  test('Rejeita KM inicial negativo ou ausente para moto', () async {
    await expectLater(
      servico.iniciarJornada(veiculo: moto, kmInicial: -1),
      throwsA(isA<ExcecaoRegraNegocio>()),
    );
    await expectLater(
      servico.iniciarJornada(veiculo: moto),
      throwsA(isA<ExcecaoRegraNegocio>()),
    );
  });

  test(
    'Inicia jornada com carro sem exigir KM e rejeita segunda ativa',
    () async {
      final Jornada jornada = await servico.iniciarJornada(veiculo: carro);
      expect(jornada.estaAtiva, isTrue);

      final List<TrechoVeiculo> trechos = await repoJornada
          .listarTrechosPorJornada(jornada.id!);
      expect(trechos.length, 1);
      expect(trechos.first.kmInicial, isNull);

      await expectLater(
        servico.iniciarJornada(veiculo: moto, kmInicial: 1000),
        throwsA(isA<ExcecaoRegraNegocio>()),
      );
    },
  );

  test(
    'Troca moto -> carro -> moto na mesma jornada e soma KM da moto',
    () async {
      final Jornada jornada = await servico.iniciarJornada(
        veiculo: moto,
        kmInicial: 10000,
      );

      agora = DateTime(2026, 12, 4, 11, 30);
      await servico.trocarVeiculo(novoVeiculo: carro, kmFinalAtual: 10045);

      agora = DateTime(2026, 12, 4, 14, 0);
      await servico.trocarVeiculo(novoVeiculo: moto, kmInicialNovo: 10045);

      agora = DateTime(2026, 12, 4, 18, 0);
      await servico.finalizarJornada(kmFinal: 10122);

      final Jornada? ativaDepois = await repoJornada.buscarJornadaAtiva();
      expect(ativaDepois, isNull);

      final List<TrechoVeiculo> trechos = await repoJornada
          .listarTrechosPorJornada(jornada.id!);
      expect(trechos.length, 3);
      expect(trechos[1].kmInicial, isNull);
      expect(trechos[1].kmFinal, isNull);
      expect(servico.calcularDistanciaTotalMoto(trechos), 122);

      final Duration duracao = servico.calcularDuracao(
        Jornada(id: jornada.id, inicio: jornada.inicio, fim: agora),
      );
      expect(duracao, const Duration(hours: 10));
    },
  );

  test('Rejeita KM final menor que inicial sem encerrar a jornada', () async {
    await servico.iniciarJornada(veiculo: moto, kmInicial: 5000);

    await expectLater(
      servico.finalizarJornada(kmFinal: 4999),
      throwsA(isA<ExcecaoRegraNegocio>()),
    );

    final Jornada? ativa = await repoJornada.buscarJornadaAtiva();
    expect(ativa, isNotNull);
  });

  test('Aceita KM final igual ao inicial com distancia zero', () async {
    final Jornada jornada = await servico.iniciarJornada(
      veiculo: moto,
      kmInicial: 5000,
    );

    agora = DateTime(2026, 12, 4, 9, 0);
    await servico.finalizarJornada(kmFinal: 5000);

    final List<TrechoVeiculo> trechos = await repoJornada
        .listarTrechosPorJornada(jornada.id!);
    expect(servico.calcularDistanciaTotalMoto(trechos), 0);
  });

  test('Rejeita finalizacao quando ha visita aberta', () async {
    await servico.iniciarJornada(veiculo: moto, kmInicial: 5000);
    repoJornada.visitaAberta = true;

    await expectLater(
      servico.finalizarJornada(kmFinal: 5020),
      throwsA(isA<ExcecaoRegraNegocio>()),
    );

    expect(await repoJornada.buscarJornadaAtiva(), isNotNull);
  });
}

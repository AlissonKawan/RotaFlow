import '../models/jornada.dart';
import '../models/trecho_veiculo.dart';
import '../models/veiculo.dart';
import '../repositories/repositorio_jornada.dart';
import '../repositories/repositorio_veiculo.dart';

/// Excecao lancada quando uma operacao viola uma regra de negocio do RotaFlow.
class ExcecaoRegraNegocio implements Exception {
  final String mensagem;

  const ExcecaoRegraNegocio(this.mensagem);

  @override
  String toString() => mensagem;
}

/// Regras de negocio e coordenacao das operacoes de jornada e trechos de veiculo.
class ServicoJornada {
  final RepositorioJornada _repositorioJornada;
  final RepositorioVeiculo _repositorioVeiculo;
  final DateTime Function() _agora;

  ServicoJornada({
    RepositorioJornada? repositorioJornada,
    RepositorioVeiculo? repositorioVeiculo,
    DateTime Function()? relogio,
  }) : _repositorioJornada = repositorioJornada ?? RepositorioJornada(),
       _repositorioVeiculo = repositorioVeiculo ?? RepositorioVeiculo(),
       _agora = relogio ?? DateTime.now;

  /// Inicia uma nova jornada garantindo que nao haja outra ativa simultaneamente.
  Future<Jornada> iniciarJornada({
    required Veiculo veiculo,
    int? kmInicial,
  }) async {
    if (veiculo.id == null) {
      throw const ExcecaoRegraNegocio(
        'O veículo selecionado precisa estar cadastrado.',
      );
    }

    final Jornada? ativa = await _repositorioJornada.buscarJornadaAtiva();
    if (ativa != null) {
      throw const ExcecaoRegraNegocio(
        'Já existe uma jornada em andamento. Finalize-a antes de iniciar outra.',
      );
    }

    final int? kmValidado = _validarKmInicialParaTipo(veiculo.tipo, kmInicial);

    return _repositorioJornada.iniciarJornadaComTrecho(
      inicio: _agora(),
      veiculoId: veiculo.id!,
      kmInicial: kmValidado,
    );
  }

  /// Registra a troca de veiculo dentro da jornada ativa.
  Future<void> trocarVeiculo({
    required Veiculo novoVeiculo,
    int? kmFinalAtual,
    int? kmInicialNovo,
  }) async {
    if (novoVeiculo.id == null) {
      throw const ExcecaoRegraNegocio(
        'O novo veículo selecionado precisa estar cadastrado.',
      );
    }

    final Jornada? ativa = await _repositorioJornada.buscarJornadaAtiva();
    if (ativa == null || ativa.id == null) {
      throw const ExcecaoRegraNegocio('Não há jornada em andamento.');
    }

    final TrechoVeiculo? trechoAtual = await _repositorioJornada
        .buscarTrechoAtivo(ativa.id!);
    if (trechoAtual == null || trechoAtual.id == null) {
      throw const ExcecaoRegraNegocio(
        'Nenhum trecho de veículo ativo encontrado na jornada.',
      );
    }

    if (trechoAtual.veiculoId == novoVeiculo.id) {
      throw const ExcecaoRegraNegocio(
        'Selecione um veículo diferente do atual para registrar a troca.',
      );
    }

    final Veiculo? veiculoAtual = await _repositorioVeiculo.buscarPorId(
      trechoAtual.veiculoId,
    );
    if (veiculoAtual == null) {
      throw const ExcecaoRegraNegocio(
        'Veículo do trecho atual não encontrado.',
      );
    }

    final int? kmFinalValidado = _validarKmFinalParaTrecho(
      veiculoAtual.tipo,
      trechoAtual.kmInicial,
      kmFinalAtual,
    );
    final int? kmInicialValidado = _validarKmInicialParaTipo(
      novoVeiculo.tipo,
      kmInicialNovo,
    );

    await _repositorioJornada.trocarVeiculoNaJornada(
      trechoAtualId: trechoAtual.id!,
      jornadaId: ativa.id!,
      novoVeiculoId: novoVeiculo.id!,
      momentoTroca: _agora(),
      kmFinalAtual: kmFinalValidado,
      kmInicialNovo: kmInicialValidado,
    );
  }

  /// Finaliza a jornada ativa apos validar visita aberta e KM final (se moto).
  Future<void> finalizarJornada({int? kmFinal}) async {
    final Jornada? ativa = await _repositorioJornada.buscarJornadaAtiva();
    if (ativa == null || ativa.id == null) {
      throw const ExcecaoRegraNegocio('Não há jornada em andamento.');
    }

    final bool temVisitaAberta = await _repositorioJornada.possuiVisitaAberta(
      ativa.id!,
    );
    if (temVisitaAberta) {
      throw const ExcecaoRegraNegocio(
        'Encerre a visita em andamento antes de finalizar a jornada.',
      );
    }

    final TrechoVeiculo? trechoAtual = await _repositorioJornada
        .buscarTrechoAtivo(ativa.id!);

    int? kmFinalValidado;
    if (trechoAtual != null) {
      final Veiculo? veiculoAtual = await _repositorioVeiculo.buscarPorId(
        trechoAtual.veiculoId,
      );
      if (veiculoAtual == null) {
        throw const ExcecaoRegraNegocio(
          'Veículo do trecho atual não encontrado.',
        );
      }

      kmFinalValidado = _validarKmFinalParaTrecho(
        veiculoAtual.tipo,
        trechoAtual.kmInicial,
        kmFinal,
      );
    }

    await _repositorioJornada.finalizarJornadaETrecho(
      jornadaId: ativa.id!,
      trechoAtualId: trechoAtual?.id,
      fim: _agora(),
      kmFinal: kmFinalValidado,
    );
  }

  /// Soma a distancia percorrida em todos os trechos que possuem KM (moto).
  int calcularDistanciaTotalMoto(List<TrechoVeiculo> trechos) {
    int total = 0;
    for (final TrechoVeiculo trecho in trechos) {
      final int? distancia = trecho.distanciaKm;
      if (distancia != null) {
        total += distancia;
      }
    }
    return total;
  }

  /// Calcula a duracao bruta da jornada usando os timestamps persistidos.
  Duration calcularDuracao(Jornada jornada) {
    return (jornada.fim ?? _agora()).difference(jornada.inicio);
  }

  int? _validarKmInicialParaTipo(TipoVeiculo tipo, int? kmInicial) {
    if (tipo == TipoVeiculo.carro) {
      return null;
    }

    if (kmInicial == null || kmInicial < 0) {
      throw const ExcecaoRegraNegocio(
        'Informe um KM inicial válido (maior ou igual a zero) para a moto.',
      );
    }

    return kmInicial;
  }

  int? _validarKmFinalParaTrecho(
    TipoVeiculo tipo,
    int? kmInicial,
    int? kmFinal,
  ) {
    if (tipo == TipoVeiculo.carro) {
      return null;
    }

    if (kmInicial == null) {
      throw const ExcecaoRegraNegocio(
        'Trecho de moto sem KM inicial registrado.',
      );
    }

    if (kmFinal == null) {
      throw const ExcecaoRegraNegocio('Informe o KM final da moto.');
    }

    if (kmFinal < kmInicial) {
      throw const ExcecaoRegraNegocio(
        'O KM final não pode ser menor que o KM inicial.',
      );
    }

    return kmFinal;
  }
}

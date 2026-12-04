import 'dart:async';

import 'package:flutter/material.dart';

import '../models/jornada.dart';
import '../models/trecho_veiculo.dart';
import '../models/veiculo.dart';
import '../repositories/repositorio_jornada.dart';
import '../repositories/repositorio_veiculo.dart';
import '../services/servico_jornada.dart';

/// Tela principal para iniciar, acompanhar, trocar veiculo e finalizar a jornada.
class TelaJornada extends StatefulWidget {
  final RepositorioVeiculo? repositorioVeiculo;
  final RepositorioJornada? repositorioJornada;
  final ServicoJornada? servicoJornada;

  const TelaJornada({
    super.key,
    this.repositorioVeiculo,
    this.repositorioJornada,
    this.servicoJornada,
  });

  @override
  State<TelaJornada> createState() => _TelaJornadaState();
}

class _TelaJornadaState extends State<TelaJornada> {
  late final RepositorioVeiculo _repoVeiculo;
  late final RepositorioJornada _repoJornada;
  late final ServicoJornada _servicoJornada;

  final TextEditingController _controladorKmInicial = TextEditingController();

  Timer? _cronometroTela;
  Duration _duracaoAtual = Duration.zero;

  bool _carregando = true;
  bool _processando = false;

  List<Veiculo> _veiculos = [];
  Veiculo? _veiculoSelecionado;

  Jornada? _jornadaAtiva;
  TrechoVeiculo? _trechoAtivo;
  List<TrechoVeiculo> _trechosJornada = [];

  @override
  void initState() {
    super.initState();
    _repoVeiculo = widget.repositorioVeiculo ?? RepositorioVeiculo();
    _repoJornada = widget.repositorioJornada ?? RepositorioJornada();
    _servicoJornada =
        widget.servicoJornada ??
        ServicoJornada(
          repositorioJornada: _repoJornada,
          repositorioVeiculo: _repoVeiculo,
        );
    _carregarEstado();
  }

  @override
  void dispose() {
    _cronometroTela?.cancel();
    _controladorKmInicial.dispose();
    super.dispose();
  }

  Future<void> _carregarEstado() async {
    setState(() {
      _carregando = true;
    });

    try {
      final List<Veiculo> veiculos = await _repoVeiculo.listarTodos();
      final Jornada? ativa = await _repoJornada.buscarJornadaAtiva();

      TrechoVeiculo? trechoAtivo;
      List<TrechoVeiculo> trechos = [];
      if (ativa != null && ativa.id != null) {
        trechoAtivo = await _repoJornada.buscarTrechoAtivo(ativa.id!);
        trechos = await _repoJornada.listarTrechosPorJornada(ativa.id!);
      }

      if (!mounted) return;

      Veiculo? selecionado = _veiculoSelecionado;
      if (selecionado != null) {
        final int indice = veiculos.indexWhere((v) => v.id == selecionado!.id);
        selecionado = indice >= 0 ? veiculos[indice] : null;
      }
      if (selecionado == null && veiculos.isNotEmpty) {
        selecionado = veiculos.first;
      }

      setState(() {
        _veiculos = veiculos;
        _veiculoSelecionado = selecionado;
        _jornadaAtiva = ativa;
        _trechoAtivo = trechoAtivo;
        _trechosJornada = trechos;
        _carregando = false;
      });

      _atualizarCronometro();
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
      });
      _mostrarMensagem('Erro ao carregar dados da jornada: $erro');
    }
  }

  void _atualizarCronometro() {
    _cronometroTela?.cancel();
    final Jornada? ativa = _jornadaAtiva;
    if (ativa == null) {
      setState(() {
        _duracaoAtual = Duration.zero;
      });
      return;
    }

    setState(() {
      _duracaoAtual = _servicoJornada.calcularDuracao(ativa);
    });

    _cronometroTela = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _jornadaAtiva == null) return;
      setState(() {
        _duracaoAtual = _servicoJornada.calcularDuracao(_jornadaAtiva!);
      });
    });
  }

  Future<void> _iniciarJornada() async {
    final Veiculo? veiculo = _veiculoSelecionado;
    if (veiculo == null) {
      _mostrarMensagem('Selecione um veículo para iniciar.');
      return;
    }

    int? kmInicial;
    if (veiculo.tipo == TipoVeiculo.moto) {
      final int? valor = int.tryParse(_controladorKmInicial.text.trim());
      if (valor == null) {
        _mostrarMensagem('Informe um KM inicial válido para a moto.');
        return;
      }
      kmInicial = valor;
    }

    setState(() {
      _processando = true;
    });

    try {
      await _servicoJornada.iniciarJornada(
        veiculo: veiculo,
        kmInicial: kmInicial,
      );
      _controladorKmInicial.clear();
      await _carregarEstado();
      if (!mounted) return;
      _mostrarMensagem('Jornada iniciada.');
    } on ExcecaoRegraNegocio catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(erro.mensagem);
    } catch (erro) {
      if (!mounted) return;
      _mostrarMensagem('Erro ao iniciar jornada: $erro');
    } finally {
      if (mounted) {
        setState(() {
          _processando = false;
        });
      }
    }
  }

  Future<void> _abrirDialogoTrocarVeiculo() async {
    final Veiculo? atual = _veiculoDoTrecho(_trechoAtivo);
    if (atual == null) return;

    final List<Veiculo> outros = _veiculos
        .where((v) => v.id != atual.id)
        .toList();
    if (outros.isEmpty) {
      _mostrarMensagem(
        'Cadastre outro veículo na aba Veículos para poder trocar.',
      );
      return;
    }

    Veiculo novoSelecionado = outros.first;
    String textoKmFinalAtual = '';
    String textoKmInicialNovo = '';

    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) {
        return StatefulBuilder(
          builder: (contexto, setStateDialogo) {
            return AlertDialog(
              title: const Text('Trocar veículo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (atual.tipo == TipoVeiculo.moto) ...[
                      TextField(
                        keyboardType: TextInputType.number,
                        onChanged: (valor) => textoKmFinalAtual = valor.trim(),
                        decoration: InputDecoration(
                          labelText:
                              'KM final de ${_rotuloVeiculo(atual)} (atual)',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<Veiculo>(
                      initialValue: novoSelecionado,
                      decoration: const InputDecoration(
                        labelText: 'Novo veículo',
                        border: OutlineInputBorder(),
                      ),
                      items: outros
                          .map(
                            (v) => DropdownMenuItem<Veiculo>(
                              value: v,
                              child: Text(_rotuloVeiculo(v)),
                            ),
                          )
                          .toList(),
                      onChanged: (valor) {
                        if (valor != null) {
                          setStateDialogo(() {
                            novoSelecionado = valor;
                          });
                        }
                      },
                    ),
                    if (novoSelecionado.tipo == TipoVeiculo.moto) ...[
                      const SizedBox(height: 12),
                      TextField(
                        keyboardType: TextInputType.number,
                        onChanged: (valor) => textoKmInicialNovo = valor.trim(),
                        decoration: InputDecoration(
                          labelText:
                              'KM inicial de ${_rotuloVeiculo(novoSelecionado)}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(contexto).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(contexto).pop(true),
                  child: const Text('Confirmar troca'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmar != true) return;

    int? kmFinalAtual;
    if (atual.tipo == TipoVeiculo.moto) {
      kmFinalAtual = int.tryParse(textoKmFinalAtual);
      if (kmFinalAtual == null) {
        _mostrarMensagem('Informe um KM final válido para a moto atual.');
        return;
      }
    }

    int? kmInicialNovo;
    if (novoSelecionado.tipo == TipoVeiculo.moto) {
      kmInicialNovo = int.tryParse(textoKmInicialNovo);
      if (kmInicialNovo == null) {
        _mostrarMensagem('Informe um KM inicial válido para a nova moto.');
        return;
      }
    }

    setState(() {
      _processando = true;
    });

    try {
      await _servicoJornada.trocarVeiculo(
        novoVeiculo: novoSelecionado,
        kmFinalAtual: kmFinalAtual,
        kmInicialNovo: kmInicialNovo,
      );
      await _carregarEstado();
      if (!mounted) return;
      _mostrarMensagem(
        'Veículo trocado para ${_rotuloVeiculo(novoSelecionado)}.',
      );
    } on ExcecaoRegraNegocio catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(erro.mensagem);
    } catch (erro) {
      if (!mounted) return;
      _mostrarMensagem('Erro ao trocar veículo: $erro');
    } finally {
      if (mounted) {
        setState(() {
          _processando = false;
        });
      }
    }
  }

  Future<void> _abrirDialogoFinalizarJornada() async {
    final Veiculo? atual = _veiculoDoTrecho(_trechoAtivo);
    final bool exigeKmFinal = atual != null && atual.tipo == TipoVeiculo.moto;
    String textoKmFinal = '';

    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) {
        return AlertDialog(
          title: const Text('Finalizar jornada'),
          content: exigeKmFinal
              ? TextField(
                  keyboardType: TextInputType.number,
                  onChanged: (valor) => textoKmFinal = valor.trim(),
                  decoration: InputDecoration(
                    labelText: 'KM final de ${_rotuloVeiculo(atual)}',
                    border: const OutlineInputBorder(),
                  ),
                )
              : const Text('Deseja encerrar a jornada em andamento?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(contexto).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(contexto).pop(true),
              child: const Text('Finalizar'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    int? kmFinal;
    if (exigeKmFinal) {
      kmFinal = int.tryParse(textoKmFinal);
      if (kmFinal == null) {
        _mostrarMensagem('Informe um KM final válido para a moto.');
        return;
      }
    }

    setState(() {
      _processando = true;
    });

    try {
      await _servicoJornada.finalizarJornada(kmFinal: kmFinal);
      await _carregarEstado();
      if (!mounted) return;
      _mostrarMensagem('Jornada finalizada com sucesso.');
    } on ExcecaoRegraNegocio catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(erro.mensagem);
    } catch (erro) {
      if (!mounted) return;
      _mostrarMensagem('Erro ao finalizar jornada: $erro');
    } finally {
      if (mounted) {
        setState(() {
          _processando = false;
        });
      }
    }
  }

  Veiculo? _veiculoDoTrecho(TrechoVeiculo? trecho) {
    if (trecho == null) return null;
    for (final Veiculo v in _veiculos) {
      if (v.id == trecho.veiculoId) {
        return v;
      }
    }
    return null;
  }

  String _rotuloVeiculo(Veiculo veiculo) {
    final bool temApelido =
        veiculo.apelido != null && veiculo.apelido!.isNotEmpty;
    if (temApelido) {
      return '${veiculo.apelido} (${veiculo.placa})';
    }
    return '${veiculo.placa} • ${veiculo.tipo.rotulo}';
  }

  String _formatarDuracao(Duration d) {
    final int horas = d.inHours;
    final int minutos = d.inMinutes.remainder(60);
    final int segundos = d.inSeconds.remainder(60);
    return '${horas.toString().padLeft(2, '0')}:'
        '${minutos.toString().padLeft(2, '0')}:'
        '${segundos.toString().padLeft(2, '0')}';
  }

  String _formatarHora(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  void _mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RotaFlow — Jornada'),
        actions: [
          IconButton(
            onPressed: _carregando ? null : _carregarEstado,
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _jornadaAtiva == null
          ? _construirTelaSemJornada()
          : _construirTelaJornadaAtiva(),
    );
  }

  Widget _construirTelaSemJornada() {
    if (_veiculos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Nenhum veículo cadastrado.\nCadastre um veículo na aba Veículos para iniciar sua jornada.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    final Veiculo? selecionado = _veiculoSelecionado;
    final bool ehMoto = selecionado?.tipo == TipoVeiculo.moto;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Escolha o veículo para iniciar',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Veiculo>(
            initialValue: selecionado,
            decoration: const InputDecoration(
              labelText: 'Veículo',
              border: OutlineInputBorder(),
            ),
            items: _veiculos
                .map(
                  (v) => DropdownMenuItem<Veiculo>(
                    value: v,
                    child: Text(_rotuloVeiculo(v)),
                  ),
                )
                .toList(),
            onChanged: (valor) {
              setState(() {
                _veiculoSelecionado = valor;
              });
            },
          ),
          if (ehMoto) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _controladorKmInicial,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'KM inicial (hodômetro da moto)',
                hintText: 'Ex.: 10000',
                border: OutlineInputBorder(),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Text(
              'Carro selecionado: não é necessário informar quilometragem.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _processando ? null : _iniciarJornada,
              icon: const Icon(Icons.play_arrow),
              label: Text(_processando ? 'Iniciando...' : 'Iniciar jornada'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirTelaJornadaAtiva() {
    final Jornada jornada = _jornadaAtiva!;
    final Veiculo? veiculoAtual = _veiculoDoTrecho(_trechoAtivo);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jornada em andamento',
                    style: TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatarDuracao(_duracaoAtual),
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Início às ${_formatarHora(jornada.inicio)}'),
                  if (veiculoAtual != null) ...[
                    const SizedBox(height: 4),
                    Text('Veículo atual: ${_rotuloVeiculo(veiculoAtual)}'),
                    if (_trechoAtivo?.kmInicial != null)
                      Text('KM inicial do trecho: ${_trechoAtivo!.kmInicial}'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _processando ? null : _abrirDialogoTrocarVeiculo,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Trocar veículo'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _processando ? null : _abrirDialogoFinalizarJornada,
              icon: const Icon(Icons.stop),
              label: const Text('Finalizar jornada'),
            ),
          ),
          if (_trechosJornada.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Trechos desta jornada',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._trechosJornada.map((trecho) {
              final Veiculo? veiculo = _veiculoDoTrecho(trecho);
              final String nome = veiculo != null
                  ? _rotuloVeiculo(veiculo)
                  : 'Veículo #${trecho.veiculoId}';
              final String horario = trecho.fim != null
                  ? '${_formatarHora(trecho.inicio)} - ${_formatarHora(trecho.fim!)}'
                  : 'Desde ${_formatarHora(trecho.inicio)} (atual)';
              final String kmTexto = trecho.kmInicial != null
                  ? (trecho.kmFinal != null
                        ? ' • ${trecho.kmInicial} → ${trecho.kmFinal} km (${trecho.distanciaKm} km)'
                        : ' • KM inicial: ${trecho.kmInicial}')
                  : ' • Sem contagem de KM';

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  veiculo?.tipo == TipoVeiculo.moto
                      ? Icons.two_wheeler
                      : Icons.directions_car,
                ),
                title: Text(nome),
                subtitle: Text('$horario$kmTexto'),
              );
            }),
          ],
        ],
      ),
    );
  }
}

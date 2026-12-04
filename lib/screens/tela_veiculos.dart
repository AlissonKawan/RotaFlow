import 'package:flutter/material.dart';

import '../models/veiculo.dart';
import '../repositories/repositorio_veiculo.dart';

/// Tela inicial basica para cadastro e listagem de veiculos no SQLite.
class TelaVeiculos extends StatefulWidget {
  final RepositorioVeiculo? repositorio;

  const TelaVeiculos({super.key, this.repositorio});

  @override
  State<TelaVeiculos> createState() => _TelaVeiculosState();
}

class _TelaVeiculosState extends State<TelaVeiculos> {
  late final RepositorioVeiculo _repositorio;
  final TextEditingController _controladorPlaca = TextEditingController();
  final TextEditingController _controladorApelido = TextEditingController();

  TipoVeiculo _tipoSelecionado = TipoVeiculo.moto;
  List<Veiculo> _veiculos = [];
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _repositorio = widget.repositorio ?? RepositorioVeiculo();
    _carregarVeiculos();
  }

  @override
  void dispose() {
    _controladorPlaca.dispose();
    _controladorApelido.dispose();
    super.dispose();
  }

  Future<void> _carregarVeiculos() async {
    setState(() {
      _carregando = true;
    });

    try {
      final List<Veiculo> lista = await _repositorio.listarTodos();
      if (!mounted) return;
      setState(() {
        _veiculos = lista;
        _carregando = false;
      });
    } catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
      });
      _mostrarMensagem('Erro ao carregar veículos: $erro');
    }
  }

  Future<void> _salvarVeiculo() async {
    final String placa = _controladorPlaca.text.trim().toUpperCase();
    final String apelidoTexto = _controladorApelido.text.trim();
    final String? apelido = apelidoTexto.isEmpty ? null : apelidoTexto;
    if (placa.isEmpty) {
      _mostrarMensagem('Informe a placa do veículo.');
      return;
    }

    setState(() {
      _salvando = true;
    });

    try {
      final Veiculo novoVeiculo = Veiculo(
        placa: placa,
        tipo: _tipoSelecionado,
        apelido: apelido,
      );
      await _repositorio.inserir(novoVeiculo);
      _controladorPlaca.clear();
      _controladorApelido.clear();
      await _carregarVeiculos();
      if (!mounted) return;
      _mostrarMensagem('Veículo salvo com sucesso.');
    } catch (erro) {
      if (!mounted) return;
      _mostrarMensagem('Erro ao salvar veículo: $erro');
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  void _mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RotaFlow — Veículos')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controladorPlaca,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Placa do veículo',
                hintText: 'Ex.: ABC1D23',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controladorApelido,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Apelido (opcional)',
                hintText: 'Ex.: Moto do José',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<TipoVeiculo>(
              segments: TipoVeiculo.values
                  .map(
                    (tipo) => ButtonSegment<TipoVeiculo>(
                      value: tipo,
                      label: Text(tipo.rotulo),
                      icon: Icon(
                        tipo == TipoVeiculo.moto
                            ? Icons.two_wheeler
                            : Icons.directions_car,
                      ),
                    ),
                  )
                  .toList(),
              selected: {_tipoSelecionado},
              onSelectionChanged: (selecao) {
                setState(() {
                  _tipoSelecionado = selecao.first;
                });
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _salvando ? null : _salvarVeiculo,
                child: Text(_salvando ? 'Salvando...' : 'Salvar veículo'),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Veículos cadastrados',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : _veiculos.isEmpty
                  ? const Center(
                      child: Text('Nenhum veículo cadastrado ainda.'),
                    )
                  : ListView.separated(
                      itemCount: _veiculos.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, indice) {
                        final Veiculo veiculo = _veiculos[indice];
                        final bool temApelido =
                            veiculo.apelido != null &&
                            veiculo.apelido!.isNotEmpty;
                        return ListTile(
                          leading: Icon(
                            veiculo.tipo == TipoVeiculo.moto
                                ? Icons.two_wheeler
                                : Icons.directions_car,
                          ),
                          title: Text(
                            temApelido ? veiculo.apelido! : veiculo.placa,
                          ),
                          subtitle: Text(
                            temApelido
                                ? '${veiculo.placa} • ${veiculo.tipo.rotulo}'
                                : veiculo.tipo.rotulo,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

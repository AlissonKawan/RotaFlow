import 'package:flutter/material.dart';

import '../repositories/repositorio_jornada.dart';
import '../repositories/repositorio_veiculo.dart';
import '../services/servico_jornada.dart';
import 'tela_jornada.dart';
import 'tela_veiculos.dart';

/// Tela principal com navegacao entre a aba de Jornada e a aba de Veiculos.
class TelaPrincipal extends StatefulWidget {
  final RepositorioVeiculo? repositorioVeiculo;
  final RepositorioJornada? repositorioJornada;
  final ServicoJornada? servicoJornada;

  const TelaPrincipal({
    super.key,
    this.repositorioVeiculo,
    this.repositorioJornada,
    this.servicoJornada,
  });

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _abaAtual = 0;
  int _recarregamentoJornada = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> telas = [
      TelaJornada(
        key: ValueKey(_recarregamentoJornada),
        repositorioVeiculo: widget.repositorioVeiculo,
        repositorioJornada: widget.repositorioJornada,
        servicoJornada: widget.servicoJornada,
      ),
      TelaVeiculos(repositorio: widget.repositorioVeiculo),
    ];

    return Scaffold(
      body: telas[_abaAtual],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _abaAtual,
        onDestinationSelected: (int indice) {
          setState(() {
            _abaAtual = indice;
            if (indice == 0) {
              _recarregamentoJornada++;
            }
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Jornada',
          ),
          NavigationDestination(
            icon: Icon(Icons.two_wheeler_outlined),
            selectedIcon: Icon(Icons.two_wheeler),
            label: 'Veículos',
          ),
        ],
      ),
    );
  }
}

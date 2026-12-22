import 'package:flutter/material.dart';
import 'package:rotaflow/screens/history_screen.dart';
import 'package:rotaflow/screens/profile_screen.dart';
import 'package:rotaflow/screens/report_screen.dart';
import 'package:rotaflow/screens/shift_screen.dart';
import 'package:rotaflow/screens/tela_solicitacao_servico.dart';
import 'package:rotaflow/state/app_state.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    // Open Jornada if a shift is active or profile is already configured.
    _selectedIndex =
        (widget.appState.activeShift != null ||
                widget.appState.isProfileConfigured)
            ? 0
            : 4;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final pages = [
          ShiftScreen(appState: widget.appState),
          HistoryScreen(appState: widget.appState),
          ReportScreen(appState: widget.appState),
          TelaSolicitacaoServico(appState: widget.appState),
          ProfileScreen(appState: widget.appState),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.route_outlined),
                selectedIcon: Icon(Icons.route),
                label: 'Jornada',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: 'Histórico',
              ),
              NavigationDestination(
                icon: Icon(Icons.summarize_outlined),
                selectedIcon: Icon(Icons.summarize),
                label: 'Relatório',
              ),
              NavigationDestination(
                icon: Icon(Icons.campaign_outlined),
                selectedIcon: Icon(Icons.campaign),
                label: 'Serviço',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Perfil',
              ),
            ],
          ),
        );
      },
    );
  }
}

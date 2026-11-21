import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';
import 'citas_screen.dart';
import 'dashboard_screen.dart';
import 'hubs_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  int _subTabRiesgo = 0;
  int _subTabClinica = 0;
  int _subTabCiencia = 0;
  int _refreshKey = 0;

  static const List<String> _titulos = [
    'Inicio Clínico',
    'Agenda de Citas',
    'Riesgo y Prevención',
    'Pacientes y Terapeutas',
    'Modelos y Dataset ML',
  ];

  void _navegarDesdeDashboard(int tabIndex, int subTabIndex) {
    setState(() {
      _tabIndex = tabIndex;
      if (tabIndex == 2) _subTabRiesgo = subTabIndex;
      if (tabIndex == 3) _subTabClinica = subTabIndex;
      if (tabIndex == 4) _subTabCiencia = subTabIndex;
    });
  }

  Future<void> _configurarApi() async {
    final cambio = await mostrarDialogoConfigApi(context);
    if (cambio && mounted) {
      setState(() => _refreshKey++);
      mostrarSnackBarExito(context, 'Conexión actualizada');
    }
  }

  Widget _construirCuerpo() {
    switch (_tabIndex) {
      case 0:
        return DashboardScreen(
          key: ValueKey('dash_$_refreshKey'),
          onNavegar: _navegarDesdeDashboard,
        );
      case 1:
        return CitasScreen(key: ValueKey('citas_$_refreshKey'));
      case 2:
        return RiesgoHubScreen(
          key: ValueKey('riesgo_$_refreshKey'),
          subTabInicial: _subTabRiesgo,
        );
      case 3:
        return ClinicaHubScreen(
          key: ValueKey('clinica_$_refreshKey'),
          subTabInicial: _subTabClinica,
        );
      case 4:
      default:
        return CienciaHubScreen(
          key: ValueKey('ciencia_$_refreshKey'),
          subTabInicial: _subTabCiencia,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_tabIndex]),
        actions: [
          IconButton(
            tooltip: 'Configurar URL de API',
            onPressed: _configurarApi,
            icon: const Icon(Icons.dns_outlined, color: AppTheme.primary),
          ),
          IconButton(
            tooltip: 'Recargar datos',
            onPressed: () => setState(() => _refreshKey++),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _construirCuerpo(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Citas',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics_rounded),
            label: 'Riesgo ML',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Clínica',
          ),
          NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub_rounded),
            label: 'Modelos',
          ),
        ],
      ),
    );
  }
}

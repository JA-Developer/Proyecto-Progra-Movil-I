import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';
import 'citas_page.dart';
import 'dashboard_page.dart';
import 'hubs_page.dart';

// Pantalla principal con navegación inferior y refresco coordinado de módulos.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;
  int _subTabRiesgo = 0;
  int _subTabClinica = 0;
  int _subTabCiencia = 0;
  int _refreshKey = 0;
  final List<int> _tabRefreshKeys = List<int>.filled(5, 0);

  static const List<String> _titulos = [
    'Inicio Clínico',
    'Agenda de Citas',
    'Riesgo y Prevención',
    'Gestión Clínica',
    'Ciencia de Datos ML',
  ];

  // Navega desde accesos rápidos del Dashboard hacia cualquier pestaña o sub-pestaña.
  void _navegarA(int tab, {int subTab = 0}) {
    debugPrint('Navegando a tab=$tab, subTab=$subTab');
    setState(() {
      _tabIndex = tab;
      _tabRefreshKeys[tab]++;
      if (tab == 2) _subTabRiesgo = subTab;
      if (tab == 3) _subTabClinica = subTab;
      if (tab == 4) _subTabCiencia = subTab;
    });
  }

  // Abre el diálogo informativo de SQLite local y recarga si el usuario restaura datos.
  Future<void> _abrirInfoBaseDatosLocal() async {
    final restaurado = await mostrarDialogoBaseDatosLocal(context);
    if (restaurado && mounted) {
      setState(() => _refreshKey++);
    }
  }

  // Fuerza la recarga de todas las vistas activas.
  void _recargarTodo() {
    debugPrint('Recargando vistas de la clínica...');
    setState(() => _refreshKey++);
    mostrarSnackBarExito(context, 'Datos actualizados desde SQLite local');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_titulos[_tabIndex]),
            const Text(
              'PsicoMetrics · SQLite Offline + ML',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Base de datos SQLite local',
            icon: const Icon(Icons.storage_rounded),
            onPressed: _abrirInfoBaseDatosLocal,
          ),
          IconButton(
            tooltip: 'Recargar datos',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _recargarTodo,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          DashboardPage(
            key: ValueKey('dash_${_refreshKey}_${_tabRefreshKeys[0]}'),
            onNavegar: _navegarA,
          ),
          CitasPage(
            key: ValueKey('citas_${_refreshKey}_${_tabRefreshKeys[1]}'),
          ),
          RiesgoHubPage(
            key: ValueKey('riesgo_${_refreshKey}_${_tabRefreshKeys[2]}'),
            initialSubTab: _subTabRiesgo,
            onSubTabChanged: (i) => setState(() => _subTabRiesgo = i),
          ),
          ClinicaHubPage(
            key: ValueKey('clinica_${_refreshKey}_${_tabRefreshKeys[3]}'),
            initialSubTab: _subTabClinica,
            onSubTabChanged: (i) => setState(() => _subTabClinica = i),
          ),
          CienciaHubPage(
            key: ValueKey('ciencia_${_refreshKey}_${_tabRefreshKeys[4]}'),
            initialSubTab: _subTabCiencia,
            onSubTabChanged: (i) => setState(() => _subTabCiencia = i),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() {
          if (_tabIndex != i) {
            _tabRefreshKeys[i]++;
          }
          _tabIndex = i;
        }),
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

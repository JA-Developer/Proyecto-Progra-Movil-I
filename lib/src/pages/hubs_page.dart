import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'dataset_ml_page.dart';
import 'intervenciones_page.dart';
import 'modelos_ml_page.dart';
import 'pacientes_page.dart';
import 'predicciones_page.dart';
import 'psicologos_page.dart';

// Hub de Riesgo y Prevención (Predicciones ML + Intervenciones/Recordatorios).
class RiesgoHubPage extends StatefulWidget {
  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;

  const RiesgoHubPage({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
  });

  @override
  State<RiesgoHubPage> createState() => _RiesgoHubPageState();
}

class _RiesgoHubPageState extends State<RiesgoHubPage> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
  }

  @override
  void didUpdateWidget(covariant RiesgoHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SubTabBar(
          opciones: const [
            ('Predicciones', Icons.analytics_rounded),
            ('Intervenciones', Icons.notifications_active_rounded),
          ],
          seleccionado: _subTab,
          onSeleccionado: (i) {
            setState(() => _subTab = i);
            widget.onSubTabChanged?.call(i);
          },
        ),
        Expanded(
          child: _subTab == 0
              ? const PrediccionesPage()
              : const IntervencionesPage(),
        ),
      ],
    );
  }
}

// Hub de Gestión Clínica (Pacientes + Psicólogos).
class ClinicaHubPage extends StatefulWidget {
  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;

  const ClinicaHubPage({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
  });

  @override
  State<ClinicaHubPage> createState() => _ClinicaHubPageState();
}

class _ClinicaHubPageState extends State<ClinicaHubPage> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
  }

  @override
  void didUpdateWidget(covariant ClinicaHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SubTabBar(
          opciones: const [
            ('Pacientes', Icons.personal_injury_rounded),
            ('Psicólogos', Icons.psychology_rounded),
          ],
          seleccionado: _subTab,
          onSeleccionado: (i) {
            setState(() => _subTab = i);
            widget.onSubTabChanged?.call(i);
          },
        ),
        Expanded(
          child: _subTab == 0 ? const PacientesPage() : const PsicologosPage(),
        ),
      ],
    );
  }
}

// Hub de Ciencia de Datos ML (Comparativa de Modelos + Dataset ML SQLite).
class CienciaHubPage extends StatefulWidget {
  final int initialSubTab;
  final ValueChanged<int>? onSubTabChanged;

  const CienciaHubPage({
    super.key,
    this.initialSubTab = 0,
    this.onSubTabChanged,
  });

  @override
  State<CienciaHubPage> createState() => _CienciaHubPageState();
}

class _CienciaHubPageState extends State<CienciaHubPage> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
  }

  @override
  void didUpdateWidget(covariant CienciaHubPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SubTabBar(
          opciones: const [
            ('Modelos ML', Icons.hub_rounded),
            ('Dataset ML (Vista)', Icons.table_chart_rounded),
          ],
          seleccionado: _subTab,
          onSeleccionado: (i) {
            setState(() => _subTab = i);
            widget.onSubTabChanged?.call(i);
          },
        ),
        Expanded(
          child: _subTab == 0 ? const ModelosMlPage() : const DatasetMlPage(),
        ),
      ],
    );
  }
}

class _SubTabBar extends StatelessWidget {
  final List<(String, IconData)> opciones;
  final int seleccionado;
  final ValueChanged<int> onSeleccionado;

  const _SubTabBar({
    required this.opciones,
    required this.seleccionado,
    required this.onSeleccionado,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SegmentedButton<int>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppTheme.primary.withValues(alpha: 0.14),
          selectedForegroundColor: AppTheme.primaryDark,
          backgroundColor: const Color(0xFFF8FAFC),
          side: const BorderSide(color: AppTheme.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        segments: [
          for (int i = 0; i < opciones.length; i++)
            ButtonSegment<int>(
              value: i,
              icon: Icon(opciones[i].$2, size: 17),
              label: Text(
                opciones[i].$1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
        selected: {seleccionado},
        onSelectionChanged: (set) {
          if (set.isNotEmpty) onSeleccionado(set.first);
        },
      ),
    );
  }
}

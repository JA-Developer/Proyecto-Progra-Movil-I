import 'package:flutter/material.dart';
import 'dataset_ml_screen.dart';
import 'intervenciones_screen.dart';
import 'modelos_ml_screen.dart';
import 'pacientes_screen.dart';
import 'predicciones_screen.dart';
import 'psicologos_screen.dart';

/// Hub de Predicciones e Intervenciones Preventivas.
class RiesgoHubScreen extends StatefulWidget {
  final int subTabInicial;

  const RiesgoHubScreen({super.key, this.subTabInicial = 0});

  @override
  State<RiesgoHubScreen> createState() => _RiesgoHubScreenState();
}

class _RiesgoHubScreenState extends State<RiesgoHubScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.subTabInicial;
  }

  @override
  void didUpdateWidget(covariant RiesgoHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabInicial != widget.subTabInicial) {
      _subTab = widget.subTabInicial;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.analytics_outlined),
                  label: Text('Predicciones'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.notifications_active_outlined),
                  label: Text('Intervenciones'),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (sel) => setState(() => _subTab = sel.first),
            ),
          ),
        ),
        Expanded(
          child: _subTab == 0
              ? const PrediccionesScreen()
              : const IntervencionesScreen(),
        ),
      ],
    );
  }
}

/// Hub de Pacientes y Psicólogos.
class ClinicaHubScreen extends StatefulWidget {
  final int subTabInicial;

  const ClinicaHubScreen({super.key, this.subTabInicial = 0});

  @override
  State<ClinicaHubScreen> createState() => _ClinicaHubScreenState();
}

class _ClinicaHubScreenState extends State<ClinicaHubScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.subTabInicial;
  }

  @override
  void didUpdateWidget(covariant ClinicaHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabInicial != widget.subTabInicial) {
      _subTab = widget.subTabInicial;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.people_outline_rounded),
                  label: Text('Pacientes'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.psychology_outlined),
                  label: Text('Psicólogos'),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (sel) => setState(() => _subTab = sel.first),
            ),
          ),
        ),
        Expanded(
          child: _subTab == 0
              ? const PacientesScreen()
              : const PsicologosScreen(),
        ),
      ],
    );
  }
}

/// Hub de Modelos ML y Vista Dataset ML (14 variables).
class CienciaHubScreen extends StatefulWidget {
  final int subTabInicial;

  const CienciaHubScreen({super.key, this.subTabInicial = 0});

  @override
  State<CienciaHubScreen> createState() => _CienciaHubScreenState();
}

class _CienciaHubScreenState extends State<CienciaHubScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.subTabInicial;
  }

  @override
  void didUpdateWidget(covariant CienciaHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subTabInicial != widget.subTabInicial) {
      _subTab = widget.subTabInicial;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.hub_outlined),
                  label: Text('Modelos ML'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.table_chart_outlined),
                  label: Text('Dataset (14 Vars)'),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (sel) => setState(() => _subTab = sel.first),
            ),
          ),
        ),
        Expanded(
          child: _subTab == 0
              ? const ModelosMlScreen()
              : const DatasetMlScreen(),
        ),
      ],
    );
  }
}

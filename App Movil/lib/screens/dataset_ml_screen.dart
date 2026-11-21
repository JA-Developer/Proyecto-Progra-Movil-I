import 'package:flutter/material.dart';
import '../models/dataset_ml.dart';
import '../services/dataset_ml_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class DatasetMlScreen extends StatefulWidget {
  const DatasetMlScreen({super.key});

  @override
  State<DatasetMlScreen> createState() => _DatasetMlScreenState();
}

class _DatasetMlScreenState extends State<DatasetMlScreen> {
  final DatasetMlService _service = DatasetMlService();

  List<DatasetMl> _registros = [];
  bool _cargando = true;
  String? _error;
  String _filtro = 'TODOS';

  @override
  void initState() {
    super.initState();
    _cargarDataset();
  }

  Future<void> _cargarDataset() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _service.obtenerDatasetCompleto();
      if (!mounted) return;
      setState(() {
        _registros = datos;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _cargando = false;
      });
    }
  }

  Widget _datoPill(String etiqueta, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
          children: [
            TextSpan(
              text: '$etiqueta: ',
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            TextSpan(
              text: valor,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _registros.where((r) {
      if (_filtro == 'ENTRENAMIENTO') return r.yAsistencia != null;
      if (_filtro == 'PENDIENTES') return r.yAsistencia == null;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                FilterChip(
                  selected: _filtro == 'TODOS',
                  label: Text('Todos (${_registros.length})'),
                  onSelected: (_) => setState(() => _filtro = 'TODOS'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  selected: _filtro == 'ENTRENAMIENTO',
                  label: const Text('Con Target Y'),
                  onSelected: (_) => setState(() => _filtro = 'ENTRENAMIENTO'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  selected: _filtro == 'PENDIENTES',
                  label: const Text('Futuras'),
                  onSelected: (_) => setState(() => _filtro = 'PENDIENTES'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarDataset)
                : filtrados.isEmpty
                ? const VistaVacia(
                    titulo: 'Dataset ML vacío',
                    descripcion:
                        'Registra citas en SQLite para calcular las 14 variables predictoras sin Data Leakage.',
                    icono: Icons.table_chart_outlined,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarDataset,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final d = filtrados[index];
                        return Card(
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              14,
                              0,
                              14,
                              14,
                            ),
                            title: Row(
                              children: [
                                Text(
                                  'Cita #${d.citaId} · ${d.pacienteCodigoAnonimo}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const Spacer(),
                                EstadoChip(
                                  texto: d.yAsistencia == null
                                      ? 'Y = NULL'
                                      : 'Y = ${d.yAsistencia}',
                                  color: d.yAsistencia == 1
                                      ? AppTheme.success
                                      : d.yAsistencia == 0
                                      ? AppTheme.danger
                                      : AppTheme.secondary,
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${d.diaCita} · ${d.modalidad} · Hist: ${(d.asistenciaHistorica * 100).toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _datoPill('1. Día', d.diaCita),
                                    _datoPill(
                                      '2. Hora',
                                      d.horaCita.toStringAsFixed(2),
                                    ),
                                    _datoPill(
                                      '3. Psicólogo',
                                      '#${d.psicologoId}',
                                    ),
                                    _datoPill(
                                      '4. Paciente',
                                      d.pacienteCodigoAnonimo,
                                    ),
                                    _datoPill(
                                      '5. Sesiones prev.',
                                      '${d.numSesionesPrevias}',
                                    ),
                                    _datoPill(
                                      '6. Asist. hist.',
                                      d.asistenciaHistorica.toStringAsFixed(4),
                                    ),
                                    _datoPill(
                                      '7. Inasistencias',
                                      '${d.inasistencias}',
                                    ),
                                    _datoPill(
                                      '8. Días últ. sesión',
                                      d.diasDesdeUltimaSesion == null
                                          ? 'N/A'
                                          : '${d.diasDesdeUltimaSesion} d',
                                    ),
                                    _datoPill(
                                      '9. Citas ant.',
                                      '${d.numCitasAnteriores}',
                                    ),
                                    _datoPill(
                                      '10. Anticipación',
                                      '${d.anticipacionCitaDias} d',
                                    ),
                                    _datoPill('11. Día sem.', '${d.diaSemana}'),
                                    _datoPill('12. Mes', '${d.mes}'),
                                    _datoPill('13. Modalidad', d.modalidad),
                                    _datoPill(
                                      '14. 1ª Cita',
                                      d.esPrimeraCita == 1 ? 'Sí' : 'No',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

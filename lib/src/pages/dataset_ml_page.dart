import 'package:flutter/material.dart';
import '../models/dataset_ml.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Consulta de las 15 features de ingeniería generadas en la vista vw_dataset_ml.
class DatasetMlPage extends StatefulWidget {
  const DatasetMlPage({super.key});

  @override
  State<DatasetMlPage> createState() => _DatasetMlPageState();
}

class _DatasetMlPageState extends State<DatasetMlPage> {
  bool _cargando = true;
  String? _error;
  List<DatasetMl> _filas = [];
  String _filtro = 'TODOS';

  @override
  void initState() {
    super.initState();
    _cargarDataset();
  }

  // Consulta todos los registros de la vista SQLite vw_dataset_ml.
  Future<void> _cargarDataset() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await datasetMlService.obtenerDatasetCompleto();
      if (!mounted) return;
      setState(() {
        _filas = lista;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando dataset ML: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = _filas.where((f) {
      if (_filtro == 'HISTORIAL') return f.yAsistencia != null;
      if (_filtro == 'FUTURAS') return f.yAsistencia == null;
      return true;
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Todos (${_filas.length})'),
                  selected: _filtro == 'TODOS',
                  onSelected: (_) => setState(() => _filtro = 'TODOS'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Con Target Y'),
                  selected: _filtro == 'HISTORIAL',
                  onSelected: (_) => setState(() => _filtro = 'HISTORIAL'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Futuras'),
                  selected: _filtro == 'FUTURAS',
                  onSelected: (_) => setState(() => _filtro = 'FUTURAS'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarDataset)
                : filtradas.isEmpty
                ? const VistaVacia(
                    titulo: 'Dataset vacío',
                    descripcion: 'No hay registros en vw_dataset_ml.',
                    icono: Icons.table_chart_rounded,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarDataset,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                      itemCount: filtradas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final f = filtradas[index];
                        final y = f.yAsistencia;
                        final colorY = y == null
                            ? AppTheme.secondary
                            : (y == 1 ? AppTheme.success : AppTheme.danger);
                        final labelY = y == null
                            ? 'PENDIENTE'
                            : (y == 1 ? 'Y=1 ASISTIÓ' : 'Y=0 NO ASISTIÓ');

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
                                  'Cita #${f.citaId} · ${f.pacienteCodigoAnonimo}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const Spacer(),
                                EstadoChip(texto: labelY, color: colorY),
                              ],
                            ),
                            subtitle: Text(
                              '${f.diaCita} · ${f.horaCita.toStringAsFixed(1)}h · ${f.modalidad}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            children: [
                              const Divider(),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  _datoPill(
                                    'Sesiones Previas',
                                    '${f.numSesionesPrevias}',
                                  ),
                                  _datoPill(
                                    'Asistencia Hist.',
                                    '${(f.asistenciaHistorica * 100).toStringAsFixed(0)}%',
                                  ),
                                  _datoPill(
                                    'Inasistencias',
                                    '${f.inasistencias}',
                                  ),
                                  _datoPill(
                                    'Días Últ. Sesión',
                                    f.diasDesdeUltimaSesion?.toStringAsFixed(
                                          1,
                                        ) ??
                                        'N/A',
                                  ),
                                  _datoPill(
                                    'Citas Anteriores',
                                    '${f.numCitasAnteriores}',
                                  ),
                                  _datoPill(
                                    'Anticipación (días)',
                                    f.anticipacionCitaDias.toStringAsFixed(1),
                                  ),
                                  _datoPill('Día Semana', '${f.diaSemana}'),
                                  _datoPill('Mes', '${f.mes}'),
                                  _datoPill(
                                    'Primera Cita',
                                    f.esPrimeraCita == 1 ? 'Sí' : 'No',
                                  ),
                                  _datoPill(
                                    'Psicólogo ID',
                                    '${f.psicologoId}',
                                  ),
                                ],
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

  Widget _datoPill(String label, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
          ),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

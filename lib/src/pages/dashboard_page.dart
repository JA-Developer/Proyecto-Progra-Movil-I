import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/intervencion_cita.dart';
import '../models/modelo_ml.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../models/psicologo.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Tablero inicial con KPIs clínicos, modelo ML activo y citas prioritarias.
class DashboardPage extends StatefulWidget {
  final void Function(int tab, {int subTab}) onNavegar;

  const DashboardPage({super.key, required this.onNavegar});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _cargando = true;
  String? _error;

  List<Paciente> _pacientes = [];
  List<Psicologo> _psicologos = [];
  List<Cita> _citas = [];
  List<PrediccionCita> _predicciones = [];
  List<IntervencionCita> _intervenciones = [];
  List<ModeloMl> _modelos = [];

  @override
  void initState() {
    super.initState();
    _cargarDashboard();
  }

  // Carga todos los resúmenes clínicos y métricas ML desde SQLite local.
  Future<void> _cargarDashboard() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        pacienteService.obtenerTodos(),
        psicologoService.obtenerTodos(),
        citaService.obtenerTodos(),
        prediccionCitaService.obtenerTodos(),
        intervencionCitaService.obtenerTodos(),
        modeloMlService.obtenerTodos(),
      ]);

      if (!mounted) return;
      setState(() {
        _pacientes = results[0] as List<Paciente>;
        _psicologos = results[1] as List<Psicologo>;
        _citas = results[2] as List<Cita>;
        _predicciones = results[3] as List<PrediccionCita>;
        _intervenciones = results[4] as List<IntervencionCita>;
        _modelos = results[5] as List<ModeloMl>;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando dashboard: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  ModeloMl? get _modeloActivo {
    for (final m in _modelos) {
      if (m.activoEnProduccion == 1) return m;
    }
    return _modelos.isNotEmpty ? _modelos.first : null;
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return VistaError(mensaje: _error!, onReintentar: _cargarDashboard);
    }

    final citasPorId = {for (final c in _citas) c.citaId: c};
    final citasProgramadas = _citas
        .where((c) => c.estadoCita == 'PROGRAMADA')
        .length;

    // Solo considerar la predicción más reciente por cada cita aún PROGRAMADA.
    final prediccionesActivasPorCita = <int, PrediccionCita>{};
    for (final p in _predicciones) {
      final cita = citasPorId[p.citaId];
      if (cita == null || cita.estadoCita != 'PROGRAMADA') continue;
      final previa = prediccionesActivasPorCita[p.citaId];
      if (previa == null || p.prediccionId > previa.prediccionId) {
        prediccionesActivasPorCita[p.citaId] = p;
      }
    }
    final prediccionesActivas = prediccionesActivasPorCita.values.toList();

    final perdidaEsperadaTotal = prediccionesActivas.fold<double>(
      0.0,
      (sum, p) => sum + (p.costoEsperadoVacia ?? 0.0),
    );
    final alertasPendientes = _intervenciones.where((i) {
      final cita = citasPorId[i.citaId];
      return cita != null &&
          cita.estadoCita == 'PROGRAMADA' &&
          (i.estadoEnvio == 'PENDIENTE' || i.estadoEnvio == 'ENVIADO');
    }).length;

    final prioridades = [...prediccionesActivas]
      ..sort(
        (a, b) =>
            (b.costoEsperadoVacia ?? 0).compareTo(a.costoEsperadoVacia ?? 0),
      );
    final modeloActivo = _modeloActivo;

    return RefreshIndicator(
      onRefresh: _cargarDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Banner de estado local SQLite y modelo activo en producción.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryDark, AppTheme.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.psychology_alt_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.offline_pin_rounded,
                            color: Color(0xFF86EFAC),
                            size: 15,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'SQLite Local Activa',
                            style: TextStyle(
                              color: Color(0xFFCCFBF1),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Control de Asistencia Clínica',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (modeloActivo != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Modelo activo: ${modeloActivo.codigoVersion} · AUC ${modeloActivo.rocAuc.toStringAsFixed(3)}',
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Grid de KPIs principales.
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.48,
            children: [
              KpiCard(
                titulo: 'Citas Programadas',
                valor: '$citasProgramadas',
                subtitulo: 'De ${_citas.length} registradas',
                icono: Icons.calendar_today_rounded,
                color: AppTheme.secondary,
              ),
              KpiCard(
                titulo: 'Pérdida Esperada',
                valor: '\$${perdidaEsperadaTotal.toStringAsFixed(0)}',
                subtitulo: '${prediccionesActivas.length} citas en seguimiento',
                icono: Icons.trending_down_rounded,
                color: AppTheme.danger,
              ),
              KpiCard(
                titulo: 'Pacientes',
                valor: '${_pacientes.length}',
                subtitulo: '${_psicologos.length} psicólogos activos',
                icono: Icons.people_alt_rounded,
                color: AppTheme.primary,
              ),
              KpiCard(
                titulo: 'Recordatorios',
                valor: '$alertasPendientes',
                subtitulo: 'De ${_intervenciones.length} acciones',
                icono: Icons.notifications_active_rounded,
                color: AppTheme.warning,
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'Módulos del Sistema',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),

          // Accesos directos a los módulos CRUD y ML.
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              _ModuloShortcut(
                titulo: 'Citas',
                conteo: '${_citas.length}',
                icono: Icons.event_note_rounded,
                color: AppTheme.secondary,
                onTap: () => widget.onNavegar(1),
              ),
              _ModuloShortcut(
                titulo: 'Predicciones',
                conteo: '${_predicciones.length}',
                icono: Icons.analytics_rounded,
                color: AppTheme.orange,
                onTap: () => widget.onNavegar(2, subTab: 0),
              ),
              _ModuloShortcut(
                titulo: 'Alertas',
                conteo: '${_intervenciones.length}',
                icono: Icons.campaign_rounded,
                color: AppTheme.warning,
                onTap: () => widget.onNavegar(2, subTab: 1),
              ),
              _ModuloShortcut(
                titulo: 'Pacientes',
                conteo: '${_pacientes.length}',
                icono: Icons.personal_injury_rounded,
                color: AppTheme.primary,
                onTap: () => widget.onNavegar(3, subTab: 0),
              ),
              _ModuloShortcut(
                titulo: 'Psicólogos',
                conteo: '${_psicologos.length}',
                icono: Icons.psychology_rounded,
                color: AppTheme.primaryDark,
                onTap: () => widget.onNavegar(3, subTab: 1),
              ),
              _ModuloShortcut(
                titulo: 'Modelos ML',
                conteo: '${_modelos.length}',
                icono: Icons.hub_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () => widget.onNavegar(4, subTab: 0),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Prioridad de Intervención (Riesgo)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavegar(2, subTab: 0),
                child: const Text('Ver todas'),
              ),
            ],
          ),
          const SizedBox(height: 6),

          if (prioridades.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _predicciones.isEmpty
                      ? 'Aún no hay predicciones registradas.'
                      : 'Todas las citas con predicción ya fueron cerradas.',
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
              ),
            )
          else
            ...prioridades.take(4).map((p) {
              final cita = citasPorId[p.citaId];
              final paciente = cita == null
                  ? null
                  : _pacientes
                        .where((pac) => pac.pacienteId == cita.pacienteId)
                        .firstOrNull;
              final colorRiesgo = AppTheme.colorPorRiesgo(p.nivelRiesgo);
              final probNoShow =
                  ((p.probNoAsistencia ?? (1 - p.probAsistencia)) * 100)
                      .toStringAsFixed(0);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: colorRiesgo.withValues(alpha: 0.14),
                      child: Text(
                        '$probNoShow%',
                        style: TextStyle(
                          color: colorRiesgo,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      paciente?.nombreCompleto ?? 'Cita #${p.citaId}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    subtitle: Text(
                      '${cita?.fechaHoraCita ?? 'Fecha pendiente'} · Pérdida est. \$${(p.costoEsperadoVacia ?? 0).toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    trailing: EstadoChip(
                      texto: p.nivelRiesgo ?? 'N/A',
                      color: colorRiesgo,
                    ),
                    onTap: () => widget.onNavegar(2, subTab: 0),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ModuloShortcut extends StatelessWidget {
  final String titulo;
  final String conteo;
  final IconData icono;
  final Color color;
  final VoidCallback onTap;

  const _ModuloShortcut({
    required this.titulo,
    required this.conteo,
    required this.icono,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              Text(
                '$conteo reg.',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../models/cita.dart';
import '../models/intervencion_cita.dart';
import '../models/modelo_ml.dart';
import '../models/paciente.dart';
import '../models/prediccion_cita.dart';
import '../models/psicologo.dart';
import '../services/cita_service.dart';
import '../services/intervencion_cita_service.dart';
import '../services/modelo_ml_service.dart';
import '../services/paciente_service.dart';
import '../services/prediccion_cita_service.dart';
import '../services/psicologo_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex, int subTabIndex) onNavegar;

  const DashboardScreen({super.key, required this.onNavegar});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final PacienteService _pacienteService = PacienteService();
  final PsicologoService _psicologoService = PsicologoService();
  final CitaService _citaService = CitaService();
  final ModeloMlService _modeloService = ModeloMlService();
  final PrediccionCitaService _prediccionService = PrediccionCitaService();
  final IntervencionCitaService _intervencionService =
      IntervencionCitaService();

  List<Paciente> _pacientes = [];
  List<Psicologo> _psicologos = [];
  List<Cita> _citas = [];
  List<ModeloMl> _modelos = [];
  List<PrediccionCita> _predicciones = [];
  List<IntervencionCita> _intervenciones = [];

  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
  }

  Future<void> _cargarResumen() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final resultados = await Future.wait([
        _pacienteService.obtenerTodos(),
        _psicologoService.obtenerTodos(),
        _citaService.obtenerTodos(),
        _modeloService.obtenerTodos(),
        _prediccionService.obtenerTodos(),
        _intervencionService.obtenerTodos(),
      ]);

      if (!mounted) return;
      setState(() {
        _pacientes = resultados[0] as List<Paciente>;
        _psicologos = resultados[1] as List<Psicologo>;
        _citas = resultados[2] as List<Cita>;
        _modelos = resultados[3] as List<ModeloMl>;
        _predicciones = resultados[4] as List<PrediccionCita>;
        _intervenciones = resultados[5] as List<IntervencionCita>;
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

  String _nombrePacientePorCita(int citaId) {
    for (final c in _citas) {
      if (c.citaId == citaId) {
        for (final p in _pacientes) {
          if (p.pacienteId == c.pacienteId) {
            return p.nombreCompleto;
          }
        }
      }
    }
    return 'Cita #$citaId';
  }

  Widget _accesoModulo({
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      subtitulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return VistaError(mensaje: _error!, onReintentar: _cargarResumen);
    }

    final citasProgramadas = _citas
        .where((c) => c.estadoCita == 'PROGRAMADA')
        .length;
    final intervencionesPendientes = _intervenciones
        .where((i) => i.estadoEnvio == 'PENDIENTE')
        .length;

    double perdidaEsperadaTotal = 0.0;
    for (final p in _predicciones) {
      perdidaEsperadaTotal +=
          p.costoEsperadoVacia ?? ((1.0 - p.probAsistencia) * p.costoSesionBase);
    }

    ModeloMl? modeloActivo;
    for (final m in _modelos) {
      if (m.activoEnProduccion == 1) {
        modeloActivo = m;
        break;
      }
    }

    final prediccionesOrdenadas = [..._predicciones]
      ..sort((a, b) {
        final costoA =
            a.costoEsperadoVacia ??
            ((1.0 - a.probAsistencia) * a.costoSesionBase);
        final costoB =
            b.costoEsperadoVacia ??
            ((1.0 - b.probAsistencia) * b.costoSesionBase);
        return costoB.compareTo(costoA);
      });

    return RefreshIndicator(
      onRefresh: _cargarResumen,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, Color(0xFF0E7490)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: Color(0xFF86EFAC),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'API SQLite Conectada',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (modeloActivo != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${modeloActivo.codigoVersion} · AUC ${modeloActivo.rocAuc.toStringAsFixed(3)}',
                          style: const TextStyle(
                            color: AppTheme.primaryDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Clínica Psicológica Universitaria',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Predicción probabilística de asistencia, calibración clínica y prevención de sesiones vacías.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.48,
            children: [
              KpiCard(
                titulo: 'Citas Programadas',
                valor: '$citasProgramadas',
                subtitulo: 'De ${_citas.length} citas totales',
                icono: Icons.event_available_rounded,
                color: AppTheme.secondary,
              ),
              KpiCard(
                titulo: 'Pérdida Esperada',
                valor: 'L ${perdidaEsperadaTotal.toStringAsFixed(0)}',
                subtitulo: '${_predicciones.length} citas evaluadas',
                icono: Icons.payments_outlined,
                color: AppTheme.danger,
              ),
              KpiCard(
                titulo: 'Pacientes',
                valor: '${_pacientes.length}',
                subtitulo: '${_psicologos.length} psicólogos',
                icono: Icons.people_alt_outlined,
                color: AppTheme.primary,
              ),
              KpiCard(
                titulo: 'Recordatorios',
                valor: '$intervencionesPendientes pend.',
                subtitulo: '${_intervenciones.length} acciones totales',
                icono: Icons.notifications_active_outlined,
                color: AppTheme.warning,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Módulos del Sistema (CRUD)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.35,
            children: [
              _accesoModulo(
                titulo: 'Citas',
                subtitulo: '${_citas.length} registros',
                icono: Icons.calendar_month_rounded,
                color: AppTheme.primary,
                onTap: () => widget.onNavegar(1, 0),
              ),
              _accesoModulo(
                titulo: 'Predicciones',
                subtitulo: '${_predicciones.length} evaluadas',
                icono: Icons.analytics_rounded,
                color: AppTheme.secondary,
                onTap: () => widget.onNavegar(2, 0),
              ),
              _accesoModulo(
                titulo: 'Intervenciones',
                subtitulo: '${_intervenciones.length} acciones',
                icono: Icons.notifications_active_rounded,
                color: AppTheme.warning,
                onTap: () => widget.onNavegar(2, 1),
              ),
              _accesoModulo(
                titulo: 'Pacientes',
                subtitulo: '${_pacientes.length} anónimos',
                icono: Icons.person_rounded,
                color: AppTheme.primary,
                onTap: () => widget.onNavegar(3, 0),
              ),
              _accesoModulo(
                titulo: 'Psicólogos',
                subtitulo: '${_psicologos.length} terapeutas',
                icono: Icons.psychology_rounded,
                color: AppTheme.secondary,
                onTap: () => widget.onNavegar(3, 1),
              ),
              _accesoModulo(
                titulo: 'Modelos ML',
                subtitulo: '${_modelos.length} algoritmos',
                icono: Icons.hub_rounded,
                color: AppTheme.success,
                onTap: () => widget.onNavegar(4, 0),
              ),
            ],
          ),
          const SizedBox(height: 20),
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
                onPressed: () => widget.onNavegar(2, 0),
                child: const Text('Ver todas'),
              ),
            ],
          ),
          if (prediccionesOrdenadas.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Aún no hay predicciones registradas.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            )
          else
            ...prediccionesOrdenadas.take(4).map((p) {
              final color = AppTheme.colorPorRiesgo(p.nivelRiesgo);
              final costoVacia =
                  p.costoEsperadoVacia ??
                  ((1.0 - p.probAsistencia) * p.costoSesionBase);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    onTap: () => widget.onNavegar(2, 0),
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.14),
                      child: Text(
                        '${(p.probAsistencia * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: color,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      _nombrePacientePorCita(p.citaId),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      'Cita #${p.citaId} · Riesgo ${p.nivelRiesgo ?? ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'L ${costoVacia.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: color,
                          ),
                        ),
                        const Text(
                          'Pérdida esp.',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

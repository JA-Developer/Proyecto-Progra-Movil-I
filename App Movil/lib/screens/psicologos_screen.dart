import 'package:flutter/material.dart';
import '../models/psicologo.dart';
import '../services/psicologo_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

class PsicologosScreen extends StatefulWidget {
  const PsicologosScreen({super.key});

  @override
  State<PsicologosScreen> createState() => _PsicologosScreenState();
}

class _PsicologosScreenState extends State<PsicologosScreen> {
  final PsicologoService _service = PsicologoService();
  final TextEditingController _busquedaController = TextEditingController();

  static const List<String> _roles = [
    'PRACTICANTE',
    'MAESTRANTE',
    'PSICOLOGO_PLANTA',
    'SUPERVISOR',
  ];

  List<Psicologo> _psicologos = [];
  bool _cargando = true;
  String? _error;
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargarPsicologos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _cargarPsicologos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _service.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _psicologos = datos;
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

  Future<void> _abrirFormulario({Psicologo? psicologo}) async {
    final esEdicion = psicologo != null;
    final formKey = GlobalKey<FormState>();

    final codigoCtrl = TextEditingController(
      text:
          psicologo?.codigoPsicologo ??
          'PSI-CLIN-${(_psicologos.length + 1).toString().padLeft(2, '0')}',
    );
    final nombreCtrl = TextEditingController(
      text: psicologo?.nombreCompleto ?? '',
    );
    String rolSeleccionado = _roles.contains(psicologo?.rolClinico)
        ? psicologo!.rolClinico
        : 'PRACTICANTE';
    bool activo = (psicologo?.activo ?? 1) == 1;
    bool guardando = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.psychology_rounded,
                              color: AppTheme.secondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              esEdicion
                                  ? 'Editar Psicólogo'
                                  : 'Nuevo Psicólogo',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codigoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Código Profesional',
                          hintText: 'PSI-CLIN-05',
                          prefixIcon: Icon(Icons.qr_code_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa el código'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa el nombre'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: rolSeleccionado,
                        decoration: const InputDecoration(
                          labelText: 'Rol Clínico',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        items: _roles
                            .map(
                              (rol) =>
                                  DropdownMenuItem(value: rol, child: Text(rol)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => rolSeleccionado = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Disponible para asignar citas',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        value: activo,
                        onChanged: (val) => setModalState(() => activo = val),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: guardando
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setModalState(() => guardando = true);

                                  final payload = Psicologo(
                                    psicologoId: psicologo?.psicologoId ?? 0,
                                    codigoPsicologo: codigoCtrl.text.trim(),
                                    nombreCompleto: nombreCtrl.text.trim(),
                                    rolClinico: rolSeleccionado,
                                    activo: activo ? 1 : 0,
                                  );

                                  try {
                                    if (esEdicion) {
                                      await _service.actualizar(
                                        psicologo.psicologoId,
                                        payload,
                                      );
                                    } else {
                                      await _service.crear(payload);
                                    }
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop();
                                    if (!mounted) return;
                                    mostrarSnackBarExito(
                                      context,
                                      esEdicion
                                          ? 'Psicólogo actualizado correctamente'
                                          : 'Psicólogo registrado correctamente',
                                    );
                                    _cargarPsicologos();
                                  } catch (e) {
                                    setModalState(() => guardando = false);
                                    if (!mounted) return;
                                    mostrarSnackBarError(
                                      context,
                                      e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    );
                                  }
                                },
                          icon: guardando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            esEdicion
                                ? 'Guardar Cambios'
                                : 'Registrar Psicólogo',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    codigoCtrl.dispose();
    nombreCtrl.dispose();
  }

  Future<void> _eliminarPsicologo(Psicologo psicologo) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar psicólogo',
      mensaje:
          '¿Deseas eliminar a ${psicologo.nombreCompleto} (${psicologo.codigoPsicologo})?',
    );
    if (!confirmado) return;

    try {
      await _service.eliminar(psicologo.psicologoId);
      if (!mounted) return;
      mostrarSnackBarExito(context, 'Psicólogo eliminado correctamente');
      _cargarPsicologos();
    } catch (e) {
      if (!mounted) return;
      mostrarSnackBarError(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Color _colorRol(String rol) {
    switch (rol) {
      case 'SUPERVISOR':
        return AppTheme.secondary;
      case 'PSICOLOGO_PLANTA':
        return AppTheme.primary;
      case 'MAESTRANTE':
        return AppTheme.warning;
      case 'PRACTICANTE':
      default:
        return AppTheme.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _psicologos.where((p) {
      final q = _filtro.toLowerCase();
      return p.nombreCompleto.toLowerCase().contains(q) ||
          p.codigoPsicologo.toLowerCase().contains(q) ||
          p.rolClinico.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_psicologos',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo Psicólogo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _busquedaController,
              onChanged: (val) => setState(() => _filtro = val),
              decoration: InputDecoration(
                hintText: 'Buscar psicólogo por nombre, código o rol...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _filtro.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _busquedaController.clear();
                          setState(() => _filtro = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? VistaError(mensaje: _error!, onReintentar: _cargarPsicologos)
                : filtrados.isEmpty
                ? const VistaVacia(
                    titulo: 'Sin psicólogos registrados',
                    descripcion:
                        'Agrega los terapeutas de la clínica universitaria.',
                    icono: Icons.psychology_outlined,
                  )
                : RefreshIndicator(
                    onRefresh: _cargarPsicologos,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final ps = filtrados[index];
                        final estaActivo = ps.activo == 1;

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: _colorRol(
                                      ps.rolClinico,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.psychology_rounded,
                                    color: _colorRol(ps.rolClinico),
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ps.nombreCompleto,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15.5,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          EstadoChip(
                                            texto: ps.codigoPsicologo,
                                            color: AppTheme.textDark,
                                          ),
                                          EstadoChip(
                                            texto: ps.rolClinico,
                                            color: _colorRol(ps.rolClinico),
                                          ),
                                          EstadoChip(
                                            texto: estaActivo
                                                ? 'Activo'
                                                : 'Inactivo',
                                            color: estaActivo
                                                ? AppTheme.success
                                                : AppTheme.danger,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    IconButton(
                                      tooltip: 'Editar',
                                      onPressed: () =>
                                          _abrirFormulario(psicologo: ps),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: AppTheme.secondary,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Eliminar',
                                      onPressed: () => _eliminarPsicologo(ps),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppTheme.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

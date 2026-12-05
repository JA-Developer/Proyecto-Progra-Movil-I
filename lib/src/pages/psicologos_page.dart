import 'package:flutter/material.dart';
import '../models/psicologo.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes_ui.dart';

// Gestión completa de psicólogos y terapeutas clínicos.
class PsicologosPage extends StatefulWidget {
  const PsicologosPage({super.key});

  @override
  State<PsicologosPage> createState() => _PsicologosPageState();
}

class _PsicologosPageState extends State<PsicologosPage> {
  static const List<String> _roles = [
    'PRACTICANTE',
    'MAESTRANTE',
    'PSICOLOGO_PLANTA',
    'SUPERVISOR',
  ];

  bool _cargando = true;
  String? _error;
  List<Psicologo> _psicologos = [];

  @override
  void initState() {
    super.initState();
    _cargarPsicologos();
  }

  // Carga el catálogo de psicólogos desde SQLite local.
  Future<void> _cargarPsicologos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await psicologoService.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _psicologos = lista;
        _cargando = false;
      });
    } catch (e) {
      debugPrint('Error cargando psicólogos: $e');
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Color _colorRol(String rol) {
    switch (rol) {
      case 'PSICOLOGO_PLANTA':
        return AppTheme.secondary;
      case 'MAESTRANTE':
        return AppTheme.orange;
      case 'SUPERVISOR':
        return const Color(0xFF7C3AED);
      case 'PRACTICANTE':
      default:
        return AppTheme.primary;
    }
  }

  // Abre el formulario modal para crear o editar un psicólogo.
  Future<void> _abrirFormulario({Psicologo? psicologo}) async {
    final formKey = GlobalKey<FormState>();
    final codigoCtrl = TextEditingController(
      text: psicologo?.codigoPsicologo ?? '',
    );
    final nombreCtrl = TextEditingController(
      text: psicologo?.nombreCompleto ?? '',
    );
    String rolSeleccionado = _roles.contains(psicologo?.rolClinico)
        ? psicologo!.rolClinico
        : _roles.first;
    bool activo = (psicologo?.activo ?? 1) == 1;
    bool guardando = false;
    final esEdicion = psicologo != null;

    final resultado = await showModalBottomSheet<bool>(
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
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        esEdicion ? 'Editar Psicólogo' : 'Nuevo Psicólogo',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: codigoCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Código de Psicólogo *',
                          hintText: 'Ej. PSI-005',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El código es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre Completo *',
                          hintText: 'Nombre con título profesional',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'El nombre es obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: rolSeleccionado,
                        decoration: const InputDecoration(
                          labelText: 'Rol Clínico',
                        ),
                        items: _roles
                            .map(
                              (r) => DropdownMenuItem(value: r, child: Text(r)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setModalState(() => rolSeleccionado = v);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Terapeuta Activo'),
                        subtitle: const Text(
                          'Disponible para asignación de nuevas citas',
                        ),
                        value: activo,
                        onChanged: (v) => setModalState(() => activo = v),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: guardando
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => guardando = true);
                                try {
                                  final modelo = Psicologo(
                                    psicologoId: psicologo?.psicologoId ?? 0,
                                    codigoPsicologo: codigoCtrl.text.trim(),
                                    nombreCompleto: nombreCtrl.text.trim(),
                                    rolClinico: rolSeleccionado,
                                    activo: activo ? 1 : 0,
                                  );
                                  if (esEdicion) {
                                    await psicologoService.actualizar(
                                      psicologo.psicologoId,
                                      modelo,
                                    );
                                  } else {
                                    await psicologoService.crear(modelo);
                                  }
                                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                                } catch (e) {
                                  setModalState(() => guardando = false);
                                  if (mounted) {
                                    mostrarSnackBarError(
                                      context,
                                      e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    );
                                  }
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
                          esEdicion ? 'Guardar Cambios' : 'Registrar Psicólogo',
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

    if (resultado == true) {
      if (mounted) {
        mostrarSnackBarExito(
          context,
          esEdicion ? 'Psicólogo actualizado' : 'Psicólogo creado',
        );
      }
      await _cargarPsicologos();
    }
  }

  // Elimina un psicólogo previa confirmación.
  Future<void> _eliminarPsicologo(Psicologo p) async {
    final confirmado = await confirmarEliminacion(
      context,
      titulo: 'Eliminar Psicólogo',
      mensaje: '¿Seguro que deseas eliminar a ${p.nombreCompleto}?',
    );
    if (!confirmado) return;

    try {
      await psicologoService.eliminar(p.psicologoId);
      if (mounted) {
        mostrarSnackBarExito(context, 'Psicólogo eliminado');
      }
      await _cargarPsicologos();
    } catch (e) {
      if (mounted) {
        mostrarSnackBarError(
          context,
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? VistaError(mensaje: _error!, onReintentar: _cargarPsicologos)
          : _psicologos.isEmpty
          ? const VistaVacia(
              titulo: 'Sin psicólogos',
              descripcion: 'Registra psicólogos para asignarlos a citas.',
              icono: Icons.psychology_rounded,
            )
          : RefreshIndicator(
              onRefresh: _cargarPsicologos,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                itemCount: _psicologos.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final p = _psicologos[index];
                  final activo = p.activo == 1;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: _colorRol(
                              p.rolClinico,
                            ).withValues(alpha: 0.14),
                            child: Icon(
                              Icons.psychology_rounded,
                              color: _colorRol(p.rolClinico),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nombreCompleto,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.codigoPsicologo,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    EstadoChip(
                                      texto: p.rolClinico,
                                      color: _colorRol(p.rolClinico),
                                    ),
                                    EstadoChip(
                                      texto: activo ? 'ACTIVO' : 'INACTIVO',
                                      color: activo
                                          ? AppTheme.success
                                          : AppTheme.textMuted,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'editar') {
                                _abrirFormulario(psicologo: p);
                              } else if (v == 'eliminar') {
                                _eliminarPsicologo(p);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'editar',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Editar'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'eliminar',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: AppTheme.danger,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Eliminar',
                                      style: TextStyle(color: AppTheme.danger),
                                    ),
                                  ],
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_psicologos',
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add_alt_rounded),
        label: const Text('Nuevo'),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../theme/app_theme.dart';

// Badge o píldora de color semántico para estados, modalidades o niveles de riesgo.
class EstadoChip extends StatelessWidget {
  final String texto;
  final Color color;
  final IconData? icono;

  const EstadoChip({
    super.key,
    required this.texto,
    required this.color,
    this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// Tarjeta métrica simple para el Dashboard.
class KpiCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final String subtitulo;
  final IconData icono;
  final Color color;

  const KpiCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.subtitulo,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icono, size: 18, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              valor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// Vista amigable cuando ocurre un error al acceder a la base de datos local.
class VistaError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const VistaError({
    super.key,
    required this.mensaje,
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.storage_rounded,
                    size: 36,
                    color: AppTheme.danger,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Error al acceder a la base de datos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  mensaje,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: onReintentar,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Vista amigable cuando una lista está vacía.
class VistaVacia extends StatelessWidget {
  final String titulo;
  final String descripcion;
  final IconData icono;

  const VistaVacia({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icono, size: 42, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              descripcion,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// Diálogo de confirmación estándar antes de eliminar cualquier registro.
Future<bool> confirmarEliminacion(
  BuildContext context, {
  required String titulo,
  required String mensaje,
}) async {
  final resultado = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
            const SizedBox(width: 8),
            Expanded(child: Text(titulo)),
          ],
        ),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );
  return resultado ?? false;
}

// Diálogo informativo de la base de datos SQLite local con opción de restaurar.
Future<bool> mostrarDialogoBaseDatosLocal(BuildContext context) async {
  final infoFuture = DatabaseHelper.instance.obtenerInfoBaseDatos();
  final restaurado = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      bool restaurando = false;
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Row(
              children: [
                Icon(Icons.storage_rounded, color: AppTheme.primary),
                SizedBox(width: 8),
                Expanded(child: Text('Base de Datos SQLite Local')),
              ],
            ),
            content: SingleChildScrollView(
              child: FutureBuilder<Map<String, String>>(
                future: infoFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Text(
                      'No se pudo leer la información local: ${snapshot.error}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.danger,
                      ),
                    );
                  }

                  final info = snapshot.data ?? const <String, String>{};
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'La aplicación funciona 100 % sin internet ni API externa; los datos persisten localmente en tu dispositivo.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Versión SQLite: ${info['version'] ?? '-'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tamaño local: ${info['tamanoKb'] ?? '-'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Ubicación en el dispositivo:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Text(
                          info['ruta'] ?? '-',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                          ),
                          onPressed: restaurando
                              ? null
                              : () async {
                                  final confirmar = await showDialog<bool>(
                                    context: ctx,
                                    builder: (c2) => AlertDialog(
                                      title: const Text(
                                        'Restaurar datos iniciales',
                                      ),
                                      content: const Text(
                                        'Se perderán los cambios locales y la base de datos volverá a los registros iniciales incluidos en el APK. ¿Deseas continuar?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(c2).pop(false),
                                          child: const Text('Cancelar'),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.danger,
                                          ),
                                          onPressed: () =>
                                              Navigator.of(c2).pop(true),
                                          child: const Text('Restaurar'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmar != true || !ctx.mounted) {
                                    return;
                                  }
                                  setDialogState(() => restaurando = true);
                                  try {
                                    await DatabaseHelper.instance
                                        .restaurarBaseDeDatos();
                                    if (!ctx.mounted) return;
                                    Navigator.of(ctx).pop(true);
                                  } catch (e) {
                                    if (!ctx.mounted) return;
                                    setDialogState(() => restaurando = false);
                                    mostrarSnackBarError(
                                      ctx,
                                      DatabaseHelper.traducirError(
                                        e,
                                        'restaurar base de datos',
                                      ),
                                    );
                                  }
                                },
                          icon: restaurando
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.restore_rounded),
                          label: const Text('Restaurar datos iniciales'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: restaurando
                    ? null
                    : () => Navigator.of(ctx).pop(false),
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      );
    },
  );
  return restaurado ?? false;
}

// Selector simple de fecha y hora que retorna formato ISO SQLite 'YYYY-MM-DD HH:MM:SS'.
Future<String?> seleccionarFechaHoraIso(
  BuildContext context, {
  String? valorInicial,
}) async {
  DateTime inicial = DateTime.now();
  if (valorInicial != null && valorInicial.trim().isNotEmpty) {
    final parseada = DateTime.tryParse(valorInicial.replaceFirst(' ', 'T'));
    if (parseada != null) {
      inicial = parseada;
    }
  }

  final fecha = await showDatePicker(
    context: context,
    initialDate: inicial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
  );
  if (fecha == null || !context.mounted) return null;

  final hora = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(inicial),
  );
  if (hora == null) return null;

  final combinado = DateTime(
    fecha.year,
    fecha.month,
    fecha.day,
    hora.hour,
    hora.minute,
    0,
  );
  return formatearFechaIso(combinado);
}

String formatearFechaIso(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
}

void mostrarSnackBarExito(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(mensaje)),
        ],
      ),
      backgroundColor: AppTheme.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

void mostrarSnackBarError(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(mensaje)),
        ],
      ),
      backgroundColor: AppTheme.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

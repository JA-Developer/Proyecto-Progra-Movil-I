
import 'package:flutter/material.dart';

import '../services/app_services.dart';

class DeleteAlarmaPage extends StatefulWidget {
  const DeleteAlarmaPage({super.key});

  @override
  State<DeleteAlarmaPage> createState() => _DeleteAlarmaPageState();
}

class _DeleteAlarmaPageState extends State<DeleteAlarmaPage> {
  final TextEditingController _idController = TextEditingController();

  Future<void> _eliminarAlarma() async {
    if (_idController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Debes ingresar el ID de la alarma"),
        ),
      );
      return;
    }

    try {
      final int idAlarma = int.parse(_idController.text.trim());

      // Eliminar alarma de la API.
      final mensaje = await alarmaService.eliminarAlarma(idAlarma);

      // Actualizar automáticamente la programación.
      debugPrint('Alarma eliminada. Sincronizando programación...');
      await alarmaScheduler.sincronizar();
      debugPrint('Programación actualizada correctamente.');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );

      _idController.clear();
    } catch (e) {
      debugPrint('Error al eliminar o sincronizar alarma: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error al eliminar alarma: $e"),
        ),
      );
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Eliminar Alarma"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _idController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "ID de la alarma",
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _eliminarAlarma,
              child: const Text("Eliminar Alarma"),
            ),
          ],
        ),
      ),
    );
  }
}

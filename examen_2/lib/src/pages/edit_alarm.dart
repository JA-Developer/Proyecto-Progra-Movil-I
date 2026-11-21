
import 'package:flutter/material.dart';

import '../models/alarma.dart';
import '../services/app_services.dart';

class EditAlarmaPage extends StatefulWidget {
  const EditAlarmaPage({super.key});

  @override
  State<EditAlarmaPage> createState() => _EditAlarmaPageState();
}

class _EditAlarmaPageState extends State<EditAlarmaPage> {
  final TextEditingController _idController = TextEditingController();

  TimeOfDay? _horaSeleccionada;

  int _periodicidad = 5;

  bool _estado = true;

  Future<void> _seleccionarHora() async {
    final TimeOfDay? hora = await showTimePicker(
      context: context,
      initialTime: _horaSeleccionada ?? TimeOfDay.now(),
      helpText: 'Seleccionar hora de la alarma',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (hora != null) {
      setState(() {
        _horaSeleccionada = hora;
      });
    }
  }

  String _formatearHora(TimeOfDay hora) {
    return '${hora.hour.toString().padLeft(2, '0')}:'
        '${hora.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _editarAlarma() async {
    if (_idController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Debes ingresar el ID de la alarma"),
        ),
      );
      return;
    }

    if (_horaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Debes seleccionar una hora"),
        ),
      );
      return;
    }

    try {
      final int idAlarma = int.parse(_idController.text.trim());

      final alarma = Alarma(
        id_alarma: idAlarma,
        hora: _formatearHora(_horaSeleccionada!),
        periodicidad: _periodicidad,
        estado: _estado,
      );

      // Actualizar alarma en la API.
      final mensaje = await alarmaService.editarAlarma(
        idAlarma,
        alarma,
      );

      // Actualizar automáticamente la programación.
      debugPrint('Alarma editada. Sincronizando programación...');
      await alarmaScheduler.sincronizar();
      debugPrint('Programación actualizada correctamente.');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );

      _idController.clear();

      setState(() {
        _horaSeleccionada = null;
        _periodicidad = 5;
        _estado = true;
      });
    } catch (e) {
      debugPrint('Error al editar o programar alarma: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error al editar alarma: $e"),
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
        title: const Text("Editar Alarma"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ID
            TextField(
              controller: _idController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "ID de la alarma",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // Hora
            const Text(
              "Hora de la alarma",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: _seleccionarHora,
              icon: const Icon(Icons.access_time),
              label: Text(
                _horaSeleccionada == null
                    ? "Seleccionar hora"
                    : _formatearHora(_horaSeleccionada!),
              ),
            ),

            const SizedBox(height: 20),

            // Periodicidad
            DropdownButtonFormField<int>(
              value: _periodicidad,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Periodicidad (minutos)",
              ),
              items: [5, 10, 15, 30, 60].map((minutos) {
                return DropdownMenuItem<int>(
                  value: minutos,
                  child: Text("$minutos minutos"),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _periodicidad = value;
                  });
                }
              },
            ),

            const SizedBox(height: 20),

            // Estado
            SwitchListTile(
              title: const Text("Estado"),
              subtitle: Text(
                _estado ? "Activo" : "Inactivo",
              ),
              value: _estado,
              onChanged: (value) {
                setState(() {
                  _estado = value;
                });
              },
            ),

            const SizedBox(height: 25),

            // Guardar cambios
            ElevatedButton.icon(
              onPressed: _editarAlarma,
              icon: const Icon(Icons.save),
              label: const Text("Guardar Cambios"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

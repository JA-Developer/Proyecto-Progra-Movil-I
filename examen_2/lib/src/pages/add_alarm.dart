
import 'package:flutter/material.dart';

import '../models/alarma.dart';
import '../services/app_services.dart';

class AddAlarmaPage extends StatefulWidget {
  const AddAlarmaPage({super.key});

  @override
  State<AddAlarmaPage> createState() => _AddAlarmaPageState();
}

class _AddAlarmaPageState extends State<AddAlarmaPage> {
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

  Future<void> _crearAlarma() async {
    if (_horaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Debes seleccionar una hora"),
        ),
      );
      return;
    }

    try {
      final alarma = Alarma(
        id_alarma: 0,
        hora: _formatearHora(_horaSeleccionada!),
        periodicidad: _periodicidad,
        estado: _estado,
      );

      // Guardar alarma en la API.
      final mensaje = await alarmaService.crearAlarma(alarma);

      // Actualizar automáticamente la programación.
      debugPrint('Alarma guardada. Sincronizando programación...');
      await alarmaScheduler.sincronizar();
      debugPrint('Programación actualizada correctamente.');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );

      setState(() {
        _horaSeleccionada = null;
        _periodicidad = 5;
        _estado = true;
      });
    } catch (e) {
      debugPrint('Error al crear o programar alarma: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error al agregar alarma: $e"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Agregar Alarma"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Configuración de alarma",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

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

            const SizedBox(height: 25),

            const Text(
              "Periodicidad (minutos)",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            DropdownButtonFormField<int>(
              value: _periodicidad,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Intervalo de ejecución",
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

            ElevatedButton.icon(
              onPressed: _crearAlarma,
              icon: const Icon(Icons.save),
              label: const Text("Guardar Alarma"),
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

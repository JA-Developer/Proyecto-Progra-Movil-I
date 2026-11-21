
import 'package:flutter/material.dart';

import '../models/alarma.dart';
import '../services/app_services.dart';

import 'add_alarm.dart';
import 'edit_alarm.dart';
import 'delete_alarm.dart';

class ListAlarmasPage extends StatefulWidget {
  const ListAlarmasPage({super.key});

  @override
  State<ListAlarmasPage> createState() => _ListAlarmasPageState();
}

class _ListAlarmasPageState extends State<ListAlarmasPage> {
  List<Alarma> alarmas = [];

  bool _probandoAlarma = false;

  @override
  void initState() {
    super.initState();
    _listarAlarmas();
  }

  Future<void> _listarAlarmas() async {
    try {
      final datos = await alarmaService.listarAlarmas();

      if (!mounted) return;

      setState(() {
        alarmas = datos;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al listar alarmas: $e")),
      );
    }
  }

  Future<void> _probarAlarma() async {
    if (_probandoAlarma) return;

    setState(() {
      _probandoAlarma = true;
    });

    try {
      await alarmaScheduler.probarAlarma();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Prueba de alarma ejecutada correctamente"),
        ),
      );
    } catch (e) {
      debugPrint('Error al probar alarma: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error al probar alarma: $e"),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _probandoAlarma = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Listar Alarmas"),
        actions: [
          IconButton(
            onPressed: _listarAlarmas,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Wrap(
              spacing: 10.0,
              runSpacing: 10.0,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text("Crear"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddAlarmaPage(),
                      ),
                    );

                    _listarAlarmas();
                  },
                ),

                ElevatedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text("Editar"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EditAlarmaPage(),
                      ),
                    );

                    _listarAlarmas();
                  },
                ),

                ElevatedButton.icon(
                  icon: const Icon(Icons.delete),
                  label: const Text("Eliminar"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DeleteAlarmaPage(),
                      ),
                    );

                    _listarAlarmas();
                  },
                ),

                ElevatedButton.icon(
                  icon: _probandoAlarma
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.volume_up),
                  label: Text(
                    _probandoAlarma ? "Probando..." : "Probar alarma",
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _probandoAlarma ? null : _probarAlarma,
                ),
              ],
            ),

            const SizedBox(height: 20),

            Expanded(
              child: alarmas.isEmpty
                  ? const Center(
                child: Text("No hay alarmas registradas"),
              )
                  : ListView(
                children: alarmas.map((el) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.alarm,
                        color: el.estado
                            ? Colors.green
                            : Colors.grey,
                      ),
                      title: Text("Hora: ${el.hora}"),
                      subtitle: Text(
                        "ID: ${el.id_alarma}\n"
                            "Periodicidad: ${el.periodicidad}\n"
                            "Estado: ${el.estado ? 'Activo' : 'Inactivo'}",
                      ),
                      isThreeLine: true,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

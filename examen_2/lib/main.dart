
import 'package:flutter/material.dart';
import 'src/pages/list_alarms.dart';
import 'src/services/app_services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar audio y notificaciones.
  await alarmaScheduler.inicializar();

  runApp(const MyApp());

  // Recuperar y programar las alarmas guardadas.
  try {
    await alarmaScheduler.sincronizar();
  } catch (e) {
    debugPrint('Error al recuperar alarmas: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ListAlarmasPage(),
    );
  }
}

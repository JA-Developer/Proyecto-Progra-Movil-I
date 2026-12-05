import 'package:flutter/material.dart';
import 'src/database/database_helper.dart';
import 'src/pages/home_page.dart';
import 'src/theme/app_theme.dart';

// Punto de entrada: inicializa SQLite FFI antes de montar la aplicación.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseHelper.inicializarMotor();
  runApp(const MyApp());
}

// Widget raíz de la aplicación clínica offline.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clínica Psicológica · Predicción ML',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomePage(),
    );
  }
}

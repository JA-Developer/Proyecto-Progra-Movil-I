import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/database/database_helper.dart';
import 'package:app_movil/src/theme/app_theme.dart';
import 'package:app_movil/src/widgets/componentes_ui.dart';

import '../helpers/base_datos_pruebas.dart';
import '../helpers/widget_pruebas.dart';

void main() {
  final base = BaseDatosPruebas();

  setUp(() async {
    await base.preparar();
  });

  tearDown(() async {
    await base.cerrar();
  });

  group('Widgets de apoyo', () {
    testWidgets('EstadoChip dibuja icono opcional y texto', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                EstadoChip(texto: 'SIN ICONO', color: AppTheme.primary),
                EstadoChip(
                  texto: 'CON ICONO',
                  color: AppTheme.success,
                  icono: Icons.check_rounded,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('SIN ICONO'), findsOneWidget);
      expect(find.text('CON ICONO'), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('KpiCard muestra título, valor y subtítulo', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: KpiCard(
              titulo: 'Citas Programadas',
              valor: '12',
              subtitulo: 'De 22 registradas',
              icono: Icons.calendar_today_rounded,
              color: AppTheme.secondary,
            ),
          ),
        ),
      );

      expect(find.text('Citas Programadas'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('De 22 registradas'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
    });

    testWidgets('VistaVacia y VistaError explican el estado al usuario', (
      tester,
    ) async {
      configurarPantalla(tester);
      var reintentos = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(
                  child: VistaVacia(
                    titulo: 'Sin registros',
                    descripcion: 'Agrega el primer registro.',
                    icono: Icons.inbox_rounded,
                  ),
                ),
                Expanded(
                  child: VistaError(
                    mensaje: 'Fallo de lectura',
                    onReintentar: () => reintentos++,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Sin registros'), findsOneWidget);
      expect(find.text('Agrega el primer registro.'), findsOneWidget);
      expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
      expect(find.text('Fallo de lectura'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      expect(reintentos, 1);
    });

    testWidgets('formatearFechaIso rellena con ceros a la izquierda', (
      tester,
    ) async {
      expect(
        formatearFechaIso(DateTime(2026, 1, 2, 3, 4, 5)),
        '2026-01-02 03:04:05',
      );
    });
  });

  group('Diálogos y mensajes', () {
    testWidgets('confirmarEliminacion respeta cancelar y aceptar', (
      tester,
    ) async {
      final resultados = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  resultados.add(
                    await confirmarEliminacion(
                      context,
                      titulo: 'Eliminar Paciente',
                      mensaje: '¿Deseas continuar?',
                    ),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(find.text('Eliminar Paciente'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(resultados.last, isFalse);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
      await tester.pumpAndSettle();
      expect(resultados.last, isTrue);
    });

    testWidgets('la snackbar de éxito usa el color semántico', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    mostrarSnackBarExito(context, 'Datos guardados'),
                child: const Text('Éxito'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Éxito'));
      await tester.pump();
      expect(find.text('Datos guardados'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        AppTheme.success,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('la snackbar de error usa el color semántico', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    mostrarSnackBarError(context, 'No se pudo guardar'),
                child: const Text('Error'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Error'));
      await tester.pump();
      expect(find.text('No se pudo guardar'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        AppTheme.danger,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('seleccionarFechaHoraIso permite cancelar o confirmar', (
      tester,
    ) async {
      String? seleccion;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      seleccion = await seleccionarFechaHoraIso(context);
                    },
                    child: const Text('Sin valor'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      seleccion = await seleccionarFechaHoraIso(
                        context,
                        valorInicial: '2026-10-15 09:30:00',
                      );
                    },
                    child: const Text('Con valor'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sin valor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(seleccion, isNull);

      await tester.tap(find.text('Con valor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(seleccion, isNotNull);
      expect(seleccion, matches(RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:00$')));
    });

    testWidgets('seleccionarFechaHoraIso tolera un valor inicial inválido', (
      tester,
    ) async {
      String? seleccion;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  seleccion = await seleccionarFechaHoraIso(
                    context,
                    valorInicial: 'fecha-invalida',
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(seleccion, isNull);
    });

    testWidgets('el diálogo SQLite muestra información y permite cerrar', (
      tester,
    ) async {
      bool? restaurado;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  restaurado = await mostrarDialogoBaseDatosLocal(context);
                },
                child: const Text('Abrir base'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir base'));
      await tester.pump();
      await esperarPorWidget(tester, find.textContaining('Versión SQLite:'));
      await tester.pumpAndSettle();

      expect(find.text('Base de Datos SQLite Local'), findsOneWidget);
      expect(find.textContaining('Versión SQLite:'), findsOneWidget);
      expect(find.textContaining('Tamaño local:'), findsOneWidget);
      expect(find.text(base.rutaDb), findsOneWidget);

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(restaurado, isFalse);
    });

    testWidgets('el diálogo SQLite permite cancelar la restauración', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => mostrarDialogoBaseDatosLocal(context),
                child: const Text('Abrir base'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir base'));
      await tester.pump();
      await esperarPorWidget(tester, find.text('Restaurar datos iniciales'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restaurar datos iniciales'));
      await tester.pumpAndSettle();
      expect(find.text('Restaurar datos iniciales'), findsWidgets);
      await tester.tap(find.text('Cancelar').last);
      await tester.pumpAndSettle();

      expect(find.text('Base de Datos SQLite Local'), findsOneWidget);
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
    });

    testWidgets('el diálogo SQLite restaura los datos al confirmar', (
      tester,
    ) async {
      bool? restaurado;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  restaurado = await mostrarDialogoBaseDatosLocal(context);
                },
                child: const Text('Abrir base'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir base'));
      await tester.pump();
      await esperarPorWidget(tester, find.text('Restaurar datos iniciales'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restaurar datos iniciales'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Restaurar'));
      await esperarCarga(tester, ciclos: 20);
      await tester.pumpAndSettle();

      expect(restaurado, isTrue);
      final db = await tester.runAsync(
        () => DatabaseHelper.instance.database,
      );
      expect(db, isNotNull);
    });

    testWidgets('el diálogo SQLite informa cuando no puede leer la base', (
      tester,
    ) async {
      await base.prepararRutaInvalida();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => mostrarDialogoBaseDatosLocal(context),
                child: const Text('Abrir base'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir base'));
      await tester.pump();
      await esperarPorWidget(
        tester,
        find.textContaining('No se pudo leer la información local'),
        ciclos: 80,
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No se pudo leer la información local'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
    });
  });
}

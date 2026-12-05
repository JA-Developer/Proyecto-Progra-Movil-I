import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/pages/home_page.dart';
import 'package:app_movil/src/services/app_services.dart';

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

  testWidgets('muestra el dashboard con KPIs y riesgo priorizado', (
    tester,
  ) async {
    await montarPagina(tester, const HomePage());

    expect(find.text('Inicio Clínico'), findsOneWidget);
    expect(find.text('SQLite Local Activa'), findsOneWidget);
    expect(find.text('Control de Asistencia Clínica'), findsOneWidget);
    expect(find.textContaining('Modelo activo:'), findsOneWidget);
    expect(find.text('Citas Programadas'), findsOneWidget);
    expect(find.text('Pérdida Esperada'), findsOneWidget);
    expect(find.text('Recordatorios'), findsOneWidget);
    expect(find.text('Módulos del Sistema'), findsOneWidget);
    expect(find.text('Prioridad de Intervención (Riesgo)'), findsOneWidget);
    expect(find.text('Ver todas'), findsOneWidget);
  });

  testWidgets('navega entre las pestañas y sub-pestañas inferiores', (
    tester,
  ) async {
    await montarPagina(tester, const HomePage());
    final barra = find.byType(NavigationBar);

    await tester.tap(
      find.descendant(of: barra, matching: find.text('Citas')),
    );
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Agenda de Citas'), findsOneWidget);

    await tester.tap(
      find.descendant(of: barra, matching: find.text('Riesgo ML')),
    );
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Riesgo y Prevención'), findsOneWidget);
    await tester.tap(find.text('Intervenciones'));
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Nueva Acción'), findsOneWidget);

    await tester.tap(
      find.descendant(of: barra, matching: find.text('Clínica')),
    );
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Gestión Clínica'), findsOneWidget);
    await tester.tap(find.text('Psicólogos'));
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Iris Marcela García C.'), findsOneWidget);

    await tester.tap(
      find.descendant(of: barra, matching: find.text('Modelos')),
    );
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Ciencia de Datos ML'), findsOneWidget);
    await tester.tap(find.text('Dataset ML (Vista)'));
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Todos (259)'), findsOneWidget);

    await tester.tap(
      find.descendant(of: barra, matching: find.text('Inicio')),
    );
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Inicio Clínico'), findsOneWidget);
  });

  testWidgets('los accesos rápidos del dashboard abren cada módulo', (
    tester,
  ) async {
    await montarPagina(tester, const HomePage());

    await tester.tap(find.text('Alertas'));
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Riesgo y Prevención'), findsOneWidget);
    expect(find.text('Nueva Acción'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Inicio'),
      ),
    );
    await tester.pump();
    await esperarCarga(tester);

    await tester.tap(find.text('Modelos ML'));
    await tester.pump();
    await esperarCarga(tester);
    expect(find.text('Ciencia de Datos ML'), findsOneWidget);
    expect(find.text('Re-entrenar 4 modelos con histórico'), findsOneWidget);
  });

  testWidgets('recarga los datos desde el botón superior', (tester) async {
    await montarPagina(tester, const HomePage());

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();
    await esperarCarga(tester);

    expect(
      find.text('Datos actualizados desde SQLite local'),
      findsOneWidget,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('abre y cierra el diálogo de la base local', (tester) async {
    await montarPagina(tester, const HomePage());

    await tester.tap(find.byIcon(Icons.storage_rounded));
    await tester.pump();
    await esperarPorWidget(tester, find.text('Restaurar datos iniciales'));
    await tester.pumpAndSettle();

    expect(find.text('Base de Datos SQLite Local'), findsOneWidget);
    expect(find.textContaining('Versión SQLite:'), findsOneWidget);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Base de Datos SQLite Local'), findsNothing);
  });

  testWidgets('restaura los datos iniciales desde el diálogo', (tester) async {
    await tester.runAsync(base.limpiarIntervenciones);
    await montarPagina(tester, const HomePage());

    await tester.tap(find.byIcon(Icons.storage_rounded));
    await tester.pump();
    await esperarPorWidget(tester, find.text('Restaurar datos iniciales'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restaurar datos iniciales'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Restaurar'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 60);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Base de Datos SQLite Local'), findsNothing);
    final lista = (await tester.runAsync(
      () => intervencionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 6);
    await esperarCarga(tester);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('muestra el error del dashboard y permite reintentar', (
    tester,
  ) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const HomePage());

    expect(find.text('Error al acceder a la base de datos'), findsWidgets);
    await tester.tap(find.text('Reintentar').first);
    await tester.pump();
    await esperarCarga(tester, ciclos: 10);
    expect(find.text('Error al acceder a la base de datos'), findsWidgets);
  });

  testWidgets('muestra el aviso cuando no hay predicciones', (tester) async {
    await tester.runAsync(base.limpiarPredicciones);
    await montarPagina(tester, const HomePage());

    expect(find.text('Aún no hay predicciones registradas.'), findsOneWidget);
  });

  testWidgets('usa el primer modelo si ninguno está activo', (tester) async {
    await tester.runAsync(
      () => base.ejecutarSql(
        'UPDATE modelos_ml SET activo_en_produccion = 0',
      ),
    );
    await montarPagina(tester, const HomePage());

    expect(find.textContaining('Modelo activo:'), findsOneWidget);
  });
}

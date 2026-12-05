import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/prediccion_cita.dart';
import 'package:app_movil/src/pages/predicciones_page.dart';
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

  testWidgets('lista las predicciones con su nivel de riesgo', (tester) async {
    await montarPagina(tester, const PrediccionesPage());

    expect(find.textContaining('Cita #259 · Paciente Anónimo 023'), findsOneWidget);
    expect(find.textContaining('Modelo: M1_LOGREG_V1'), findsWidgets);
    expect(find.text('RIESGO MODERADO'), findsWidgets);
    expect(find.text('RIESGO CRITICO'), findsWidgets);
    expect(find.textContaining('Pérdida esp:'), findsWidgets);
  });

  testWidgets('genera una predicción desde el formulario', (tester) async {
    await montarPagina(tester, const PrediccionesPage());

    await tester.tap(find.text('Predecir'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva Predicción ML'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(220, 0));
    await tester.pump();

    await tester.tap(find.text('Guardar Predicción'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Predicción generada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => prediccionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 7);
    await terminarAnimaciones(tester);
  });

  testWidgets('calcula la probabilidad con el modelo activo', (tester) async {
    await montarPagina(tester, const PrediccionesPage());

    await tester.tap(find.text('Predecir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calcular con Modelo ML'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 60);
    await tester.pump();

    expect(find.textContaining('Probabilidad calculada con'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('valida el snapshot de features', (tester) async {
    await montarPagina(tester, const PrediccionesPage());

    await tester.tap(find.text('Predecir'));
    await tester.pumpAndSettle();

    final snapshot = find.byType(TextFormField).last;
    await tester.enterText(snapshot, '   ');
    await tester.tap(find.text('Guardar Predicción'));
    await tester.pumpAndSettle();

    expect(find.text('El snapshot es obligatorio'), findsOneWidget);
  });

  testWidgets('edita una predicción existente', (tester) async {
    await montarPagina(tester, const PrediccionesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Editar',
    );
    expect(find.textContaining('Editar Predicción #'), findsOneWidget);

    final costo = find.byType(TextFormField).first;
    await tester.enterText(costo, '800');
    await tester.pump();

    await tester.tap(find.text('Guardar Cambios'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Predicción actualizada'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina una predicción sin intervenciones', (tester) async {
    await tester.runAsync(
      () => prediccionCitaService.crear(
        PrediccionCita(
          prediccionId: 0,
          citaId: 4,
          modeloId: 3,
          probAsistencia: 0.1234,
          costoSesionBase: 500,
          featuresSnapshot: '{"e2e": true}',
        ),
      ),
    );
    await montarPagina(tester, const PrediccionesPage());

    // La cita #4 ya está cerrada (ASISTIO), por lo que no aparece en ACTIVAS.
    expect(find.textContaining('Asist: 12%'), findsNothing);

    await tester.tap(find.text('CERRADAS'));
    await tester.pumpAndSettle();

    expect(find.text('CITA ASISTIO'), findsOneWidget);
    expect(find.text('Predicción previa: CRITICO'), findsOneWidget);
    expect(find.text('RIESGO CRITICO'), findsNothing);

    final tarjeta = find
        .ancestor(
          of: find.textContaining('Asist: 12%'),
          matching: find.byType(Card),
        )
        .first;
    final menu = find.descendant(
      of: tarjeta,
      matching: find.byType(PopupMenuButton<String>),
    );

    await elegirEnMenu(tester, menu, 'Eliminar');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Predicción eliminada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => prediccionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 6);
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina una predicción y desvincula sus intervenciones', (
    tester,
  ) async {
    await montarPagina(tester, const PrediccionesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Predicción eliminada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => prediccionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 5);
    await terminarAnimaciones(tester);
  });

  testWidgets('muestra un estado vacío sin predicciones', (tester) async {
    await tester.runAsync(base.limpiarPredicciones);

    await montarPagina(tester, const PrediccionesPage());

    expect(find.text('Sin predicciones ML'), findsOneWidget);
  });

  testWidgets('muestra el error y el aviso sin catálogos', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const PrediccionesPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);

    await tester.tap(find.text('Predecir'));
    await tester.pump();
    expect(
      find.text('Debe haber al menos una cita y un modelo ML en la base de datos.'),
      findsOneWidget,
    );
    await terminarAnimaciones(tester);
  });
}

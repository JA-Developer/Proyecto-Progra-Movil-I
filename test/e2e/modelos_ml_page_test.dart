import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/pages/modelos_ml_page.dart';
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

  testWidgets('compara los cuatro modelos y sus métricas', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    expect(find.text('M1_LOGREG_V1'), findsOneWidget);
    expect(find.text('M2_RF_V1'), findsOneWidget);
    expect(find.text('M3_XGB_V1'), findsOneWidget);
    expect(find.text('M4_BAYES_V1'), findsOneWidget);
    expect(find.text('ACTIVO'), findsOneWidget);
    expect(find.text('ROC-AUC'), findsNWidgets(4));
    expect(find.text('Curva de Calibración (Predicho vs Real)'), findsWidgets);
  });

  testWidgets('re-entrena los modelos con el histórico real', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    await tester.tap(find.text('Re-entrenar 4 modelos con histórico'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 150);
    await tester.pump();

    expect(find.textContaining('Modelos actualizados. Activo:'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('registra un modelo manualmente', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    await tester.tap(find.text('Nuevo Modelo'));
    await tester.pumpAndSettle();
    expect(find.text('Registrar Modelo ML'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'M5_MANUAL_V1');
    await tester.tap(find.text('Registrar Modelo'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Modelo registrado'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => modeloMlService.obtenerTodos(),
    ))!;
    expect(lista.length, 5);
    await terminarAnimaciones(tester);
  });

  testWidgets('valida el código y el rango de las métricas', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    await tester.tap(find.text('Nuevo Modelo'));
    await tester.pumpAndSettle();

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), '');
    await tester.enterText(campos.at(1), '2');
    await tester.tap(find.text('Registrar Modelo'));
    await tester.pumpAndSettle();

    expect(find.text('Requerido'), findsOneWidget);
    expect(find.text('0.0 a 1.0'), findsOneWidget);
  });

  testWidgets('edita las métricas de un modelo', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Editar',
    );
    expect(find.textContaining('Editar M4_BAYES_V1'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), '0.95');
    await tester.tap(find.text('Guardar Cambios'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Modelo actualizado'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => modeloMlService.obtenerTodos(),
    ))!;
    expect(
      lista.firstWhere((m) => m.codigoVersion == 'M4_BAYES_V1').rocAuc,
      0.95,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina un modelo sin predicciones asociadas', (tester) async {
    await montarPagina(tester, const ModelosMlPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    expect(find.text('Eliminar M4_BAYES_V1'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Modelo eliminado'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => modeloMlService.obtenerTodos(),
    ))!;
    expect(lista.length, 3);
    await terminarAnimaciones(tester);
  });

  testWidgets('avisa cuando el modelo está en uso por predicciones', (
    tester,
  ) async {
    await montarPagina(tester, const ModelosMlPage());

    await tester.scrollUntilVisible(
      find.text('M1_LOGREG_V1'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final tarjeta = find
        .ancestor(
          of: find.text('M1_LOGREG_V1'),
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

    expect(find.textContaining('registros relacionados'), findsWidgets);
    await terminarAnimaciones(tester);
  });

  testWidgets('muestra un estado vacío sin modelos', (tester) async {
    await tester.runAsync(() async {
      await base.limpiarPredicciones();
      await base.ejecutarSql('DELETE FROM modelos_ml');
    });

    await montarPagina(tester, const ModelosMlPage());

    expect(find.text('Sin modelos ML'), findsOneWidget);
  });

  testWidgets('muestra el error de SQLite al listar modelos', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const ModelosMlPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 10);
    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
  });
}

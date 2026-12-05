import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/psicologo.dart';
import 'package:app_movil/src/pages/psicologos_page.dart';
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

  testWidgets('muestra el catálogo con roles clínicos y estados', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    expect(find.text('Lic. Elena Banegas'), findsOneWidget);
    expect(find.text('SUPERVISOR'), findsOneWidget);
    expect(find.text('PSICOLOGO_PLANTA'), findsOneWidget);
    expect(find.text('MAESTRANTE'), findsOneWidget);
    expect(find.text('PRACTICANTE'), findsOneWidget);
    expect(find.text('ACTIVO'), findsNWidgets(4));
  });

  testWidgets('registra un psicólogo desde el formulario modal', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    expect(find.text('Nuevo Psicólogo'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'PSI-TEST-99');
    await tester.enterText(campos.at(1), 'Lic. Prueba E2E');
    await tester.tap(find.byType(SwitchListTile));

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SUPERVISOR').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrar Psicólogo'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Psicólogo creado'), findsOneWidget);
    final creados = (await tester.runAsync(
      () => psicologoService.obtenerTodos(),
    ))!;
    final nuevo = creados.firstWhere(
      (p) => p.codigoPsicologo == 'PSI-TEST-99',
    );
    expect(nuevo.rolClinico, 'SUPERVISOR');
    expect(nuevo.activo, 0);
    await terminarAnimaciones(tester);
  });

  testWidgets('valida los campos obligatorios del psicólogo', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar Psicólogo'));
    await tester.pumpAndSettle();

    expect(find.text('El código es obligatorio'), findsOneWidget);
    expect(find.text('El nombre es obligatorio'), findsOneWidget);
  });

  testWidgets('edita un psicólogo existente', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Editar',
    );
    expect(find.text('Editar Psicólogo'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(1), 'Lic. Elena Banegas Editada');
    await tester.tap(find.text('Guardar Cambios'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Psicólogo actualizado'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => psicologoService.obtenerTodos(),
    ))!;
    expect(
      lista.any((p) => p.nombreCompleto == 'Lic. Elena Banegas Editada'),
      isTrue,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina un psicólogo sin citas tras confirmar', (tester) async {
    await tester.runAsync(
      () => psicologoService.crear(
        Psicologo(
          psicologoId: 0,
          codigoPsicologo: 'PSI-BORRAR-1',
          nombreCompleto: 'Psicólogo Borrar E2E',
          rolClinico: 'PRACTICANTE',
          activo: 1,
        ),
      ),
    );
    await montarPagina(tester, const PsicologosPage());

    final tarjeta = find
        .ancestor(
          of: find.text('Psicólogo Borrar E2E'),
          matching: find.byType(Card),
        )
        .first;
    final menu = find.descendant(
      of: tarjeta,
      matching: find.byType(PopupMenuButton<String>),
    );

    await elegirEnMenu(tester, menu, 'Eliminar');
    expect(find.text('Eliminar Psicólogo'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Psicólogo eliminado'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => psicologoService.obtenerTodos(),
    ))!;
    expect(lista.length, 4);
    await terminarAnimaciones(tester);
  });

  testWidgets('avisa cuando el psicólogo tiene citas asociadas', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.textContaining('registros relacionados'), findsWidgets);
    await terminarAnimaciones(tester);
  });

  testWidgets('cancela la eliminación de un psicólogo', (tester) async {
    await montarPagina(tester, const PsicologosPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    final lista = (await tester.runAsync(
      () => psicologoService.obtenerTodos(),
    ))!;
    expect(lista.length, 4);
  });

  testWidgets('muestra un estado vacío sin psicólogos', (tester) async {
    await tester.runAsync(() async {
      await base.limpiarCitas();
      await base.ejecutarSql('DELETE FROM psicologos');
    });

    await montarPagina(tester, const PsicologosPage());

    expect(find.text('Sin psicólogos'), findsOneWidget);
  });

  testWidgets('muestra el error de SQLite al listar psicólogos', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const PsicologosPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 10);
    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/pages/intervenciones_page.dart';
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

  testWidgets('lista las intervenciones y filtra por estado', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    expect(find.textContaining('Cita #259 · Paciente Anónimo 023'), findsOneWidget);
    expect(find.text('PENDIENTE'), findsWidgets);
    expect(find.text('CONFIRMADO_PACIENTE'), findsWidgets);

    await tester.tap(find.text('PENDIENTE').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Cita #259 ·'), findsNothing);

    await tester.tap(find.text('TODOS'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cita #259'), findsOneWidget);
  });

  testWidgets('marca una intervención como enviada', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    await tester.tap(find.text('Marcar Enviado').first);
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();
    expect(find.text('Estado actualizado a ENVIADO'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('marca una intervención como confirmada por el paciente', (
    tester,
  ) async {
    await montarPagina(tester, const IntervencionesPage());

    await tester.tap(find.text('Confirmó').first);
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();
    expect(find.text('Estado actualizado a CONFIRMADO_PACIENTE'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('crea una intervención desde el formulario', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    await tester.tap(find.text('Nueva Acción'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva Intervención Preventiva'), findsOneWidget);

    await tester.tap(find.text('Crear Intervención'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Intervención programada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => intervencionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 7);
    await terminarAnimaciones(tester);
  });

  testWidgets('edita una intervención existente', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Editar',
    );
    expect(find.textContaining('Editar Intervención #'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIN_RESPUESTA').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar Cambios'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Intervención actualizada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => intervencionCitaService.obtenerTodos(),
    ))!;
    expect(lista.any((i) => i.estadoEnvio == 'SIN_RESPUESTA'), isTrue);
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina una intervención tras confirmar', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    expect(find.textContaining('Eliminar Intervención #'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Intervención eliminada'), findsOneWidget);
    final lista = (await tester.runAsync(
      () => intervencionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 5);
    await terminarAnimaciones(tester);
  });

  testWidgets('cancela la eliminación de una intervención', (tester) async {
    await montarPagina(tester, const IntervencionesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    final lista = (await tester.runAsync(
      () => intervencionCitaService.obtenerTodos(),
    ))!;
    expect(lista.length, 6);
  });

  testWidgets('muestra un estado vacío sin intervenciones', (tester) async {
    await tester.runAsync(base.limpiarIntervenciones);

    await montarPagina(tester, const IntervencionesPage());

    expect(find.text('Sin intervenciones'), findsOneWidget);
  });

  testWidgets('muestra el error y el aviso sin citas', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const IntervencionesPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);

    await tester.tap(find.text('Nueva Acción'));
    await tester.pump();
    expect(find.text('No hay citas registradas.'), findsOneWidget);
    await terminarAnimaciones(tester);
  });
}

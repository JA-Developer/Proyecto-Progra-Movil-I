import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/pages/citas_page.dart';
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

  testWidgets('lista las citas y aplica filtros por estado', (tester) async {
    await montarPagina(tester, const CitasPage());

    expect(find.text('Paciente Anónimo 023'), findsOneWidget);
    expect(find.text('Cita: 2026-07-18 14:00:00 · \$500'), findsOneWidget);
    expect(find.text('PROGRAMADA'), findsWidgets);

    await tester.tap(find.text('NO_ASISTIO').first);
    await tester.pumpAndSettle();
    expect(find.text('PROGRAMADA'), findsOneWidget); // Solo el chip de filtro
    expect(find.text('NO_ASISTIO'), findsWidgets);

    await tester.tap(find.text('TODAS'));
    await tester.pumpAndSettle();
    expect(find.text('Paciente Anónimo 023'), findsOneWidget);
  });

  testWidgets('agenda una cita nueva con el formulario', (tester) async {
    await montarPagina(tester, const CitasPage());

    await tester.tap(find.text('Nueva Cita'));
    await tester.pumpAndSettle();
    expect(find.text('Nueva Cita'), findsWidgets);

    final modalidad = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(modalidad);
    await tester.pumpAndSettle();
    await tester.tap(find.text('VIRTUAL').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agendar Cita'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Cita agendada'), findsOneWidget);
    final citas = (await tester.runAsync(() => citaService.obtenerTodos()))!;
    expect(citas.length, 260);
    await terminarAnimaciones(tester);
  });

  testWidgets('agenda una cita marcada como asistida y sincroniza ML', (
    tester,
  ) async {
    await montarPagina(tester, const CitasPage());

    await tester.tap(find.text('Nueva Cita'));
    await tester.pumpAndSettle();

    // El cuarto desplegable del formulario corresponde al estado de la cita.
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ASISTIO').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agendar Cita'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 60);
    await tester.pump();

    expect(find.text('Cita agendada'), findsOneWidget);
    final citas = (await tester.runAsync(() => citaService.obtenerTodos()))!;
    expect(citas.any((c) => c.estadoCita == 'ASISTIO'), isTrue);
    await terminarAnimaciones(tester);
  });

  testWidgets('valida el costo de la cita', (tester) async {
    await montarPagina(tester, const CitasPage());

    await tester.tap(find.text('Nueva Cita'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'abc');
    await tester.tap(find.text('Agendar Cita'));
    await tester.pumpAndSettle();

    expect(find.text('Costo inválido'), findsOneWidget);
  });

  testWidgets('edita una cita y la marca como no asistida', (tester) async {
    await montarPagina(tester, const CitasPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Editar',
    );
    expect(find.textContaining('Editar Cita #'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('NO_ASISTIO').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar Cambios'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 60);
    await tester.pump();

    expect(find.text('Cita actualizada'), findsOneWidget);
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina una cita cerrada y recalcula los modelos', (tester) async {
    await montarPagina(tester, const CitasPage());

    await tester.tap(find.text('NO_ASISTIO').first);
    await tester.pumpAndSettle();

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    expect(find.textContaining('Eliminar Cita #'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 60);
    await tester.pump();

    expect(find.text('Cita eliminada'), findsOneWidget);
    final citas = (await tester.runAsync(() => citaService.obtenerTodos()))!;
    expect(citas.length, 258);
    await terminarAnimaciones(tester);
  });

  testWidgets('cancela la eliminación de una cita', (tester) async {
    await montarPagina(tester, const CitasPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    final citas = (await tester.runAsync(() => citaService.obtenerTodos()))!;
    expect(citas.length, 259);
  });

  testWidgets('muestra un estado vacío sin citas', (tester) async {
    await tester.runAsync(base.limpiarCitas);

    await montarPagina(tester, const CitasPage());

    expect(find.text('Sin citas'), findsOneWidget);
  });

  testWidgets('muestra el error de SQLite y el aviso sin catálogos', (
    tester,
  ) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const CitasPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);

    await tester.tap(find.text('Nueva Cita'));
    await tester.pump();
    expect(
      find.text('Necesitas al menos un paciente y un psicólogo registrados.'),
      findsOneWidget,
    );
    await terminarAnimaciones(tester);
  });
}

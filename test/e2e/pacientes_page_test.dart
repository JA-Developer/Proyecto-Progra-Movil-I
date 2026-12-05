import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/paciente.dart';
import 'package:app_movil/src/pages/pacientes_page.dart';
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

  testWidgets('muestra el listado de pacientes y permite buscar', (tester) async {
    await montarPagina(tester, const PacientesPage());

    expect(find.text('Andrea Carolina Mejía'), findsOneWidget);
    expect(find.text('PAC-UNAH-001 · Tel: +504 9912-3401'), findsOneWidget);
    expect(find.text('Consiente recordatorios'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'Kevin');
    await tester.pump();
    expect(find.text('Kevin Mauricio Castillo'), findsOneWidget);
    expect(find.text('Andrea Carolina Mejía'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'no-existe');
    await tester.pump();
    expect(find.text('Sin pacientes'), findsOneWidget);
    expect(
      find.text('No hay pacientes que coincidan con la búsqueda.'),
      findsOneWidget,
    );

    // El botón de limpiar vuelve a mostrar el catálogo completo.
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('Andrea Carolina Mejía'), findsOneWidget);
  });

  testWidgets('registra un paciente desde el formulario modal', (tester) async {
    await montarPagina(tester, const PacientesPage());

    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    expect(find.text('Nuevo Paciente'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'PAC-UNAH-099');
    await tester.enterText(campos.at(1), 'Paciente Prueba E2E');
    await tester.enterText(campos.at(2), '+504 9000-0000');
    await tester.tap(find.text('Registrar Paciente'));

    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Paciente creado'), findsOneWidget);
    final creado = (await tester.runAsync(
      () => pacienteService.obtenerTodos(),
    ))!;
    expect(
      creado.any((p) => p.codigoAnonimo == 'PAC-UNAH-099'),
      isTrue,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('valida los campos obligatorios del paciente', (tester) async {
    await montarPagina(tester, const PacientesPage());

    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar Paciente'));
    await tester.pumpAndSettle();

    expect(find.text('El código es obligatorio'), findsOneWidget);
    expect(find.text('El nombre es obligatorio'), findsOneWidget);
    expect(find.text('El teléfono es obligatorio'), findsOneWidget);
  });

  testWidgets('edita un paciente existente', (tester) async {
    await montarPagina(tester, const PacientesPage());

    await elegirEnMenu(tester, find.byType(PopupMenuButton<String>).first, 'Editar');
    expect(find.text('Editar Paciente'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(1), 'Andrea Mejía Editada');
    await tester.tap(find.text('Guardar Cambios'));

    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Paciente actualizado'), findsOneWidget);
    final editado = (await tester.runAsync(
      () => pacienteService.obtenerTodos(),
    ))!;
    expect(
      editado.any((p) => p.nombreCompleto == 'Andrea Mejía Editada'),
      isTrue,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('elimina un paciente tras confirmar', (tester) async {
    await tester.runAsync(
      () => pacienteService.crear(
        Paciente(
          pacienteId: 0,
          codigoAnonimo: 'PAC-BORRAR-1',
          nombreCompleto: 'Paciente Borrar E2E',
          telefonoContacto: '0000-0000',
          consienteRecordatorios: 0,
        ),
      ),
    );
    await montarPagina(tester, const PacientesPage());

    await tester.enterText(find.byType(TextField).first, 'Borrar');
    await tester.pump();

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    expect(find.text('Eliminar Paciente'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Eliminar'));
    await tester.pump();
    await esperarCarga(tester);
    await tester.pump();

    expect(find.text('Paciente eliminado'), findsOneWidget);
    final restantes = (await tester.runAsync(
      () => pacienteService.obtenerTodos(),
    ))!;
    expect(
      restantes.any((p) => p.codigoAnonimo == 'PAC-BORRAR-1'),
      isFalse,
    );
    await terminarAnimaciones(tester);
  });

  testWidgets('avisa cuando SQLite no permite eliminar un paciente con citas', (
    tester,
  ) async {
    await montarPagina(tester, const PacientesPage());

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

  testWidgets('cancela la eliminación de un paciente', (tester) async {
    await montarPagina(tester, const PacientesPage());

    await elegirEnMenu(
      tester,
      find.byType(PopupMenuButton<String>).first,
      'Eliminar',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();

    final pacientes = (await tester.runAsync(
      () => pacienteService.obtenerTodos(),
    ))!;
    expect(pacientes.length, 8);
  });

  testWidgets('muestra un estado vacío cuando no hay pacientes', (tester) async {
    await tester.runAsync(() async {
      await base.limpiarCitas();
      await base.ejecutarSql('DELETE FROM pacientes');
    });

    await montarPagina(tester, const PacientesPage());

    expect(find.text('Sin pacientes'), findsOneWidget);
  });

  testWidgets('muestra el error de SQLite y permite reintentar', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const PacientesPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('muestra error al guardar sin conexión válida', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const PacientesPage());

    await tester.tap(find.text('Nuevo'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'PAC-ERR-1');
    await tester.enterText(campos.at(1), 'Error Prueba');
    await tester.enterText(campos.at(2), '0000');
    await tester.tap(find.text('Registrar Paciente'));

    await tester.pump();
    await esperarCarga(tester, ciclos: 20);
    await tester.pump();

    expect(find.textContaining('Error'), findsWidgets);
  });

  test('el servicio de pacientes expone el modelo', () {
    final paciente = Paciente(
      pacienteId: 1,
      codigoAnonimo: 'PAC-1',
      nombreCompleto: 'Prueba',
      telefonoContacto: '1',
      consienteRecordatorios: 1,
    );
    expect(paciente.toMap()['codigo_anonimo'], 'PAC-1');
  });
}

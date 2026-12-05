import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/pages/dataset_ml_page.dart';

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

  testWidgets('lista las filas de la vista vw_dataset_ml', (tester) async {
    await montarPagina(tester, const DatasetMlPage());

    expect(find.text('Todos (259)'), findsOneWidget);
    expect(find.text('Con Target Y'), findsOneWidget);
    expect(find.text('Futuras'), findsOneWidget);
    expect(find.text('Cita #1 · PAC-UNAH-001'), findsOneWidget);
    expect(find.text('Y=1 ASISTIÓ'), findsWidgets);
  });

  testWidgets('expande una fila y muestra la ingeniería de variables', (
    tester,
  ) async {
    await montarPagina(tester, const DatasetMlPage());

    await tester.tap(find.text('Cita #1 · PAC-UNAH-001'));
    await tester.pumpAndSettle();

    expect(find.text('Sesiones Previas'), findsOneWidget);
    expect(find.text('Asistencia Hist.'), findsOneWidget);
    expect(find.text('Inasistencias'), findsOneWidget);
    expect(find.text('Días Últ. Sesión'), findsOneWidget);
    expect(find.text('Citas Anteriores'), findsOneWidget);
    expect(find.text('Anticipación (días)'), findsOneWidget);
    expect(find.text('Día Semana'), findsOneWidget);
    expect(find.text('Mes'), findsOneWidget);
    expect(find.text('Primera Cita'), findsOneWidget);
    expect(find.text('Psicólogo ID'), findsOneWidget);
  });

  testWidgets('filtra por registros con target y futuras', (tester) async {
    await montarPagina(tester, const DatasetMlPage());

    await tester.tap(find.text('Con Target Y'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Y=1 ASISTIÓ'), findsWidgets);
    expect(find.text('PENDIENTE'), findsNothing);

    await tester.tap(find.text('Futuras'));
    await tester.pumpAndSettle();
    expect(find.text('PENDIENTE'), findsWidgets);
    expect(find.textContaining('Y=1 ASISTIÓ'), findsNothing);

    await tester.tap(find.text('Todos (259)'));
    await tester.pumpAndSettle();
    expect(find.text('Cita #1 · PAC-UNAH-001'), findsOneWidget);
  });

  testWidgets('muestra un estado vacío cuando no hay citas', (tester) async {
    await tester.runAsync(base.limpiarCitas);

    await montarPagina(tester, const DatasetMlPage());

    expect(find.text('Dataset vacío'), findsOneWidget);
    expect(find.text('Todos (0)'), findsOneWidget);
  });

  testWidgets('muestra el error de SQLite al consultar la vista', (tester) async {
    await base.prepararRutaInvalida();
    await montarPagina(tester, const DatasetMlPage());

    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await esperarCarga(tester, ciclos: 10);
    expect(find.text('Error al acceder a la base de datos'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/models/cita.dart';
import 'package:app_movil/src/models/prediccion_cita.dart';
import 'package:app_movil/src/pages/home_page.dart';
import 'package:app_movil/src/pages/intervenciones_page.dart';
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

  Future<Cita> obtenerCitaPorId(WidgetTester tester, int citaId) async {
    final citas = (await tester.runAsync(() => citaService.obtenerTodos()))!;
    return citas.firstWhere((c) => c.citaId == citaId);
  }

  Future<void> actualizarEstadoCita(
    WidgetTester tester,
    int citaId,
    String nuevoEstado,
  ) async {
    final cita = await obtenerCitaPorId(tester, citaId);
    final actualizada = Cita(
      citaId: cita.citaId,
      pacienteId: cita.pacienteId,
      psicologoId: cita.psicologoId,
      modalidad: cita.modalidad,
      fechaHoraSolicitud: cita.fechaHoraSolicitud,
      fechaHoraCita: cita.fechaHoraCita,
      costoSesion: cita.costoSesion,
      estadoCita: nuevoEstado,
    );
    await tester.runAsync(() => citaService.actualizar(citaId, actualizada));
  }

  testWidgets(
    'flujo completo UI: editar cita crítica a ASISTIO actualiza Dashboard, Predicciones e Intervenciones automáticamente',
    (tester) async {
      final prediccionesIniciales = (await tester.runAsync(
        () => prediccionCitaService.obtenerTodos(),
      ))!;
      final predCritica = prediccionesIniciales.firstWhere(
        (p) => p.nivelRiesgo == 'CRITICO',
      );
      final citaCritica = await obtenerCitaPorId(tester, predCritica.citaId);
      final pacientes = (await tester.runAsync(
        () => pacienteService.obtenerTodos(),
      ))!;
      final pacienteCritico = pacientes.firstWhere(
        (p) => p.pacienteId == citaCritica.pacienteId,
      );

      final perdidaInicial = prediccionesIniciales.fold<double>(
        0.0,
        (s, p) => s + (p.costoEsperadoVacia ?? 0.0),
      );
      final perdidaEsperadaDespues =
          perdidaInicial - (predCritica.costoEsperadoVacia ?? 0.0);

      await montarPagina(tester, const HomePage());

      // Estado inicial en Inicio Clínico: cita crítica aparece como prioridad.
      expect(find.text('6 citas en seguimiento'), findsOneWidget);
      expect(find.text('\$${perdidaInicial.toStringAsFixed(0)}'), findsOneWidget);
      expect(find.text(pacienteCritico.nombreCompleto), findsOneWidget);
      expect(find.text('CRITICO'), findsWidgets);

      // Navegar a la pestaña Citas desde la barra inferior.
      final barra = find.byType(NavigationBar);
      await tester.tap(find.descendant(of: barra, matching: find.text('Citas')));
      await tester.pump();
      await esperarCarga(tester);
      expect(find.text('Agenda de Citas'), findsOneWidget);

      // Filtrar por PROGRAMADA y editar la cita crítica a ASISTIO desde el modal.
      await tester.tap(find.widgetWithText(ChoiceChip, 'PROGRAMADA'));
      await tester.pumpAndSettle();

      final tarjetaCita = find
          .ancestor(
            of: find.text(pacienteCritico.nombreCompleto),
            matching: find.byType(Card),
          )
          .first;
      await tester.scrollUntilVisible(
        tarjetaCita,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final menuCita = find.descendant(
        of: tarjetaCita,
        matching: find.byType(PopupMenuButton<String>),
      );
      await elegirEnMenu(tester, menuCita, 'Editar');
      expect(
        find.text('Editar Cita #${citaCritica.citaId}'),
        findsOneWidget,
      );

      // Cambiar estado de PROGRAMADA a ASISTIO y guardar.
      await tester.tap(find.text('PROGRAMADA').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ASISTIO').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guardar Cambios'));
      await tester.pump();
      await esperarCarga(tester);
      await tester.pump();
      expect(find.text('Cita actualizada'), findsOneWidget);

      // Volver a Inicio SIN pulsar recargar: debe actualizarse automáticamente.
      await tester.tap(
        find.descendant(of: barra, matching: find.text('Inicio')),
      );
      await tester.pump();
      await esperarCarga(tester);

      expect(find.text('5 citas en seguimiento'), findsOneWidget);
      expect(
        find.text('\$${perdidaEsperadaDespues.toStringAsFixed(0)}'),
        findsOneWidget,
      );
      expect(find.text(pacienteCritico.nombreCompleto), findsNothing);

      // Ir a Riesgo ML -> Predicciones: la cita ya no aparece en ACTIVAS.
      await tester.tap(
        find.descendant(of: barra, matching: find.text('Riesgo ML')),
      );
      await tester.pump();
      await esperarCarga(tester);

      expect(
        find.textContaining('Cita #${citaCritica.citaId} ·'),
        findsNothing,
      );

      // Al pasar a CERRADAS aparece con estado CITA ASISTIO y sin alarma activa.
      await tester.tap(find.text('CERRADAS'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Cita #${citaCritica.citaId} ·'),
        findsOneWidget,
      );
      expect(find.text('CITA ASISTIO'), findsOneWidget);
      expect(find.text('Predicción previa: CRITICO'), findsOneWidget);
      expect(find.text('RIESGO CRITICO'), findsNothing);
      expect(find.textContaining('Pérdida esp:'), findsNothing);

      // En TODAS siguen existiendo los 6 registros históricos.
      await tester.tap(find.text('TODAS'));
      await tester.pumpAndSettle();
      expect(find.text('CITA ASISTIO'), findsOneWidget);

      // En Intervenciones, la acción de la cita ya asistida muestra CITA ASISTIO
      // y oculta los botones de envío rápido.
      await tester.tap(find.text('Intervenciones'));
      await tester.pump();
      await esperarCarga(tester);

      final tarjetaIntervencion = find
          .ancestor(
            of: find.textContaining('Cita #${citaCritica.citaId} ·'),
            matching: find.byType(Card),
          )
          .first;
      expect(
        find.descendant(
          of: tarjetaIntervencion,
          matching: find.text('CITA ASISTIO'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tarjetaIntervencion,
          matching: find.text('Marcar Enviado'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: tarjetaIntervencion,
          matching: find.text('Confirmó'),
        ),
        findsNothing,
      );

      await terminarAnimaciones(tester);
    },
  );

  testWidgets(
    'cerrar todas las citas con distintos estados limpia riesgo activo en Dashboard y Predicciones',
    (tester) async {
      final estadosCierre = [
        (citaId: 254, estado: 'ASISTIO'),
        (citaId: 255, estado: 'NO_ASISTIO'),
        (citaId: 256, estado: 'CANCELADA_TARDIA'),
        (citaId: 257, estado: 'CANCELADA_A_TIEMPO'),
        (citaId: 258, estado: 'ANULADA_CLINICA'),
        (citaId: 259, estado: 'ASISTIO'),
      ];

      for (final item in estadosCierre) {
        await actualizarEstadoCita(tester, item.citaId, item.estado);
      }

      // Verificar Dashboard sin riesgos activos ni pérdida esperada.
      await montarPagina(tester, const HomePage());

      expect(find.text('0 citas en seguimiento'), findsOneWidget);
      expect(find.text('\$0'), findsOneWidget);
      expect(
        find.text('Todas las citas con predicción ya fueron cerradas.'),
        findsOneWidget,
      );
      expect(find.text('CRITICO'), findsNothing);
      expect(find.text('ALTO'), findsNothing);

      // Verificar Predicciones: ACTIVAS vacía y CERRADAS con todos los estados.
      await montarPagina(tester, const PrediccionesPage());
      expect(find.text('Sin citas activas en riesgo'), findsOneWidget);
      expect(find.text('RIESGO CRITICO'), findsNothing);

      await tester.tap(find.text('CERRADAS'));
      await tester.pumpAndSettle();

      expect(find.text('CITA ASISTIO'), findsWidgets);
      expect(find.text('CITA NO_ASISTIO'), findsOneWidget);
      expect(find.text('CITA CANCELADA_TARDIA'), findsOneWidget);
      expect(find.text('CITA CANCELADA_A_TIEMPO'), findsOneWidget);
      expect(find.text('CITA ANULADA_CLINICA'), findsOneWidget);
      expect(find.textContaining('Pérdida esp:'), findsNothing);
    },
  );

  testWidgets(
    'reabrir una cita de ASISTIO a PROGRAMADA restaura el monitoreo de riesgo',
    (tester) async {
      final preds = (await tester.runAsync(
        () => prediccionCitaService.obtenerTodos(),
      ))!;
      final predCritica = preds.firstWhere((p) => p.nivelRiesgo == 'CRITICO');

      // Cerrar cita -> desaparece de ACTIVAS.
      await actualizarEstadoCita(tester, predCritica.citaId, 'ASISTIO');
      await montarPagina(tester, const PrediccionesPage());
      expect(
        find.textContaining('Cita #${predCritica.citaId} ·'),
        findsNothing,
      );

      // Reabrir a PROGRAMADA -> reaparece en ACTIVAS con su riesgo crítico.
      await actualizarEstadoCita(tester, predCritica.citaId, 'PROGRAMADA');
      await montarPagina(
        tester,
        const PrediccionesPage(key: ValueKey('reabierta')),
      );
      expect(
        find.textContaining('Cita #${predCritica.citaId} ·'),
        findsOneWidget,
      );
      expect(find.text('RIESGO CRITICO'), findsWidgets);
    },
  );

  testWidgets(
    'múltiples predicciones sobre la misma cita programada no duplican pérdida ni prioridad en Dashboard',
    (tester) async {
      final predsIniciales = (await tester.runAsync(
        () => prediccionCitaService.obtenerTodos(),
      ))!;
      final predCritica = predsIniciales.firstWhere(
        (p) => p.nivelRiesgo == 'CRITICO',
      );
      final perdidaBaseSinCritica = predsIniciales
          .where((p) => p.citaId != predCritica.citaId)
          .fold<double>(0.0, (s, p) => s + (p.costoEsperadoVacia ?? 0.0));

      // Insertar una nueva predicción más reciente para la misma cita con riesgo BAJO (5% no-show -> $25).
      await tester.runAsync(
        () => prediccionCitaService.crear(
          PrediccionCita(
            prediccionId: 0,
            citaId: predCritica.citaId,
            modeloId: predCritica.modeloId,
            probAsistencia: 0.95,
            costoSesionBase: 500,
            featuresSnapshot: '{"recalculo": true}',
          ),
        ),
      );

      await montarPagina(tester, const HomePage());

      // Deben seguir siendo 6 citas en seguimiento (no 7) y usar la nueva pérdida ($25).
      expect(find.text('6 citas en seguimiento'), findsOneWidget);
      final perdidaEsperada = perdidaBaseSinCritica + 25.0;
      expect(
        find.text('\$${perdidaEsperada.toStringAsFixed(0)}'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Intervenciones muestra chip CITA NO_ASISTIO cuando la cita falla y oculta botones pendientes',
    (tester) async {
      await actualizarEstadoCita(tester, 255, 'NO_ASISTIO');
      await montarPagina(tester, const IntervencionesPage());

      final tarjeta = find
          .ancestor(
            of: find.textContaining('Cita #255 ·'),
            matching: find.byType(Card),
          )
          .first;
      expect(
        find.descendant(of: tarjeta, matching: find.text('CITA NO_ASISTIO')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tarjeta, matching: find.text('Marcar Enviado')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'cerrar cita crítica como ASISTIO la incorpora al histórico ML y re-entrenar 4 modelos funciona',
    (tester) async {
      await actualizarEstadoCita(tester, 255, 'ASISTIO');

      final dataset = (await tester.runAsync(
        () => datasetMlService.obtenerDatasetCompleto(),
      ))!;
      final cerradas = dataset.where((d) => d.yAsistencia != null).toList();
      expect(cerradas.length, 254);

      final fila255 = dataset.firstWhere((d) => d.citaId == 255);
      expect(fila255.yAsistencia, 1);

      final modelos = (await tester.runAsync(
        () => motorMlService.entrenarYActualizarModelos(),
      ))!;
      expect(modelos.length, 4);
      expect(modelos.where((m) => m.activoEnProduccion == 1).length, 1);
      for (final m in modelos) {
        expect(m.rocAuc, inInclusiveRange(0.5, 1.0));
        expect(m.brierScore, inInclusiveRange(0.0, 0.5));
      }
    },
  );
}

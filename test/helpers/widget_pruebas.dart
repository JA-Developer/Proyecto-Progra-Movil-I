import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/theme/app_theme.dart';

// Usa una pantalla amplia para que formularios y tarjetas se dibujen sin desbordes.
void configurarPantalla(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

// Monta una página aislada con el tema real de la aplicación.
Future<void> montarPagina(WidgetTester tester, Widget pagina) async {
  configurarPantalla(tester);
  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.lightTheme, home: pagina),
  );
  await esperarCarga(tester);
}

// Deja correr las tareas reales de SQLite mientras se refresca la interfaz.
Future<void> esperarCarga(
  WidgetTester tester, {
  int ciclos = 60,
  Duration pausa = const Duration(milliseconds: 30),
}) async {
  for (var i = 0; i < ciclos; i++) {
    await tester.runAsync(() => Future<void>.delayed(pausa));
    await tester.pump();
  }
}

// Espera hasta que un widget aparezca o se agoten los ciclos de refresco.
Future<void> esperarPorWidget(
  WidgetTester tester,
  Finder finder, {
  int ciclos = 60,
  Duration pausa = const Duration(milliseconds: 50),
}) async {
  for (var i = 0; i < ciclos; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(() => Future<void>.delayed(pausa));
    await tester.pump();
  }
}

// Abre un menú de opciones y selecciona una acción por su texto.
Future<void> elegirEnMenu(
  WidgetTester tester,
  Finder menu,
  String opcion,
) async {
  await tester.tap(menu.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcion).last);
  await tester.pumpAndSettle();
}

// Espera a que terminen las animaciones y los mensajes temporales.
Future<void> terminarAnimaciones(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

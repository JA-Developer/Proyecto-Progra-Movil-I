import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_movil/main.dart';

void main() {
  testWidgets('App renders main navigation bar cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ClinicaPsicologiaApp());

    expect(find.text('Inicio Clínico'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Citas'), findsOneWidget);
    expect(find.text('Riesgo ML'), findsOneWidget);
    expect(find.text('Clínica'), findsOneWidget);
    expect(find.text('Modelos'), findsOneWidget);
  });
}

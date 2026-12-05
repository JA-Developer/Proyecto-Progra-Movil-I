import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_movil/src/theme/app_theme.dart';

void main() {
  group('Colores por nivel de riesgo', () {
    test('asigna un color distinto a cada nivel clínico', () {
      expect(AppTheme.colorPorRiesgo('BAJO'), AppTheme.success);
      expect(AppTheme.colorPorRiesgo('MODERADO'), AppTheme.warning);
      expect(AppTheme.colorPorRiesgo('ALTO'), AppTheme.orange);
      expect(AppTheme.colorPorRiesgo('CRITICO'), AppTheme.danger);
    });

    test('usa el color neutro cuando el riesgo no existe', () {
      expect(AppTheme.colorPorRiesgo(null), AppTheme.textMuted);
      expect(AppTheme.colorPorRiesgo('DESCONOCIDO'), AppTheme.textMuted);
    });
  });

  group('Colores por estado de cita', () {
    test('diferencia asistencia, programación y cancelaciones', () {
      expect(AppTheme.colorPorEstadoCita('ASISTIO'), AppTheme.success);
      expect(AppTheme.colorPorEstadoCita('PROGRAMADA'), AppTheme.secondary);
      expect(AppTheme.colorPorEstadoCita('NO_ASISTIO'), AppTheme.danger);
      expect(AppTheme.colorPorEstadoCita('CANCELADA_TARDIA'), AppTheme.danger);
      expect(
        AppTheme.colorPorEstadoCita('CANCELADA_A_TIEMPO'),
        AppTheme.warning,
      );
    });

    test('usa el color neutro para estados no contemplados', () {
      expect(AppTheme.colorPorEstadoCita('ANULADA_CLINICA'), AppTheme.textMuted);
      expect(AppTheme.colorPorEstadoCita('OTRO'), AppTheme.textMuted);
    });
  });

  group('Colores por estado de envío', () {
    test('refleja el avance del recordatorio', () {
      expect(
        AppTheme.colorPorEstadoEnvio('CONFIRMADO_PACIENTE'),
        AppTheme.success,
      );
      expect(AppTheme.colorPorEstadoEnvio('ENVIADO'), AppTheme.secondary);
      expect(AppTheme.colorPorEstadoEnvio('PENDIENTE'), AppTheme.warning);
      expect(
        AppTheme.colorPorEstadoEnvio('SOLICITA_REPROGRAMAR'),
        AppTheme.orange,
      );
      expect(AppTheme.colorPorEstadoEnvio('SIN_RESPUESTA'), AppTheme.danger);
    });

    test('usa el color de alerta para estados desconocidos', () {
      expect(AppTheme.colorPorEstadoEnvio('OTRO'), AppTheme.danger);
    });
  });

  group('Tema claro', () {
    test('configura Material 3 y los colores institucionales', () {
      final tema = AppTheme.lightTheme;

      expect(tema.useMaterial3, isTrue);
      expect(tema.colorScheme.primary, AppTheme.primary);
      expect(tema.scaffoldBackgroundColor, AppTheme.background);
      expect(tema.appBarTheme.backgroundColor, Colors.white);
      expect(tema.appBarTheme.foregroundColor, AppTheme.textDark);
      expect(tema.cardTheme.color, AppTheme.surface);
      expect(tema.navigationBarTheme.backgroundColor, Colors.white);
    });

    test('resuelve el estilo de la barra de navegación seleccionada', () {
      final tema = AppTheme.lightTheme;
      final seleccionado = tema.navigationBarTheme.labelTextStyle?.resolve({
        WidgetState.selected,
      });
      final normal = tema.navigationBarTheme.labelTextStyle?.resolve({});

      expect(seleccionado?.color, AppTheme.primary);
      expect(seleccionado?.fontWeight, FontWeight.w700);
      expect(normal?.color, AppTheme.textMuted);
      expect(normal?.fontWeight, FontWeight.w500);
    });
  });
}

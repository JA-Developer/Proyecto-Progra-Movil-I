import 'package:flutter/material.dart';

/// Paleta clínica-académica y helpers de color semántico para toda la App.
class AppTheme {
  static const Color primary = Color(0xFF0F766E); // Teal clínico profundo
  static const Color primaryDark = Color(0xFF115E59);
  static const Color secondary = Color(0xFF2563EB); // Azul analítico
  static const Color background = Color(0xFFF4F7FB);
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);

  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color orange = Color(0xFFEA580C);
  static const Color danger = Color(0xFFDC2626);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: secondary,
      surface: surface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: textMuted,
          );
        }),
      ),
    );
  }

  static Color colorPorRiesgo(String? riesgo) {
    switch (riesgo) {
      case 'BAJO':
        return success;
      case 'MODERADO':
        return warning;
      case 'ALTO':
        return orange;
      case 'CRITICO':
        return danger;
      default:
        return textMuted;
    }
  }

  static Color colorPorEstadoCita(String estado) {
    switch (estado) {
      case 'ASISTIO':
        return success;
      case 'PROGRAMADA':
        return secondary;
      case 'NO_ASISTIO':
      case 'CANCELADA_TARDIA':
        return danger;
      case 'CANCELADA_A_TIEMPO':
        return warning;
      case 'ANULADA_CLINICA':
      default:
        return textMuted;
    }
  }

  static Color colorPorEstadoEnvio(String estado) {
    switch (estado) {
      case 'CONFIRMADO_PACIENTE':
        return success;
      case 'ENVIADO':
        return secondary;
      case 'PENDIENTE':
        return warning;
      case 'SOLICITA_REPROGRAMAR':
        return orange;
      case 'SIN_RESPUESTA':
      default:
        return danger;
    }
  }
}

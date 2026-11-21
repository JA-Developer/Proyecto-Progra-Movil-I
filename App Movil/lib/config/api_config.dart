import 'package:flutter/foundation.dart';

/// Configuración central de la URL base de la API .NET Core.
class ApiConfig {
  static String _customBaseUrl = '';

  /// Devuelve la URL base por defecto según la plataforma:
  /// - Android Emulator: http://10.0.2.2:5180/api (apunta al localhost del PC)
  /// - Web / Windows / macOS / Linux / iOS Simulator: http://localhost:5180/api
  static String get defaultBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5180/api';
    }
    return 'http://localhost:5180/api';
  }

  static String get baseUrl {
    if (_customBaseUrl.isNotEmpty) {
      return _customBaseUrl;
    }
    return defaultBaseUrl;
  }

  static void setBaseUrl(String nuevaUrl) {
    final limpia = nuevaUrl.trim().replaceAll(RegExp(r'/+$'), '');
    _customBaseUrl = limpia;
  }

  static void resetBaseUrl() {
    _customBaseUrl = '';
  }
}

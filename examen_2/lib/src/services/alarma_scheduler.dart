
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/alarma.dart';
import 'alarma_service.dart';

class AlarmaScheduler {
  final AlarmaService _service;

  final AudioPlayer _player = AudioPlayer();

  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  final Map<int, Timer> _timers = {};

  AlarmaScheduler(this._service);

  Future<void> inicializar() async {
    await _player.setReleaseMode(ReleaseMode.stop);

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    const windows = WindowsInitializationSettings(
      appName: 'Sistema de Alarmas',
      appUserModelId: 'com.example.sistema_alarmas',
      guid: 'd49b0314-ee7a-4626-bf79-97cdb8a991bb',
    );

    const settings = InitializationSettings(
      android: android,
      windows: windows,
    );

    await _notifications.initialize(settings: settings);

    await _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    debugPrint('AlarmaScheduler inicializado correctamente');
  }

  // Recuperar y programar alarmas activas.
  Future<void> sincronizar() async {
    final alarmas = await _service.listarAlarmas();

    // Cancelar programaciones anteriores.
    for (final timer in _timers.values) {
      timer.cancel();
    }

    _timers.clear();

    debugPrint('Sincronizando ${alarmas.length} alarmas');

    for (final alarma in alarmas) {
      if (alarma.estado) {
        _programar(alarma);
      } else {
        debugPrint('Alarma ${alarma.id_alarma} desactivada');
      }
    }
  }

  // Programar una alarma.
  void _programar(Alarma alarma) {
    try {
      final hora = _parseHora(alarma.hora);
      final ahora = DateTime.now();

      var proxima = DateTime(
        ahora.year,
        ahora.month,
        ahora.day,
        hora.hour,
        hora.minute,
      );

      // Si la hora ya pasó, programar para mañana.
      if (!proxima.isAfter(ahora)) {
        proxima = proxima.add(const Duration(days: 1));
      }

      final espera = proxima.difference(ahora);

      debugPrint('------------------------------');
      debugPrint('ALARMA PROGRAMADA: ${alarma.id_alarma}');
      debugPrint('Hora guardada: ${alarma.hora}');
      debugPrint('Hora de ejecución: $proxima');
      debugPrint('Tiempo restante: $espera');
      debugPrint('Periodicidad: ${alarma.periodicidad} minutos');
      debugPrint('------------------------------');

      _timers[alarma.id_alarma] = Timer(espera, () async {
        if (!_timers.containsKey(alarma.id_alarma)) return;

        debugPrint('EJECUTANDO ALARMA: ${alarma.id_alarma}');

        await _disparar(alarma.id_alarma);

        // Si sigue programada, comenzar las repeticiones.
        if (_timers.containsKey(alarma.id_alarma)) {
          _timers[alarma.id_alarma] = Timer.periodic(
            Duration(minutes: alarma.periodicidad),
                (_) {
              debugPrint('REPETICIÓN ALARMA: ${alarma.id_alarma}');
              _disparar(alarma.id_alarma);
            },
          );
        }
      });
    } catch (e) {
      debugPrint(
        'ERROR PROGRAMANDO ALARMA ${alarma.id_alarma}: $e',
      );
    }
  }

  // Ejecutar sonido y notificación.
  Future<void> _disparar(int id) async {
    if (!_timers.containsKey(id)) return;

    try {
      await _notifications.show(
        id: id,
        title: '¡Alarma!',
        body: 'Es momento de revisar tu alarma.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'alarmas',
            'Alarmas',
            channelDescription: 'Notificaciones de alarmas',
            importance: Importance.max,
            priority: Priority.high,
          ),
          windows: WindowsNotificationDetails(),
        ),
      );

      await _player.stop();

      await _player.play(
        AssetSource('sounds/alarm.mp3'),
      );

      debugPrint('Sonido reproducido para alarma $id');
    } catch (e) {
      debugPrint('Error ejecutando alarma $id: $e');
    }
  }

  // Probar sonido y notificación inmediatamente.
  Future<void> probarAlarma() async {
    debugPrint('EJECUTANDO PRUEBA DE ALARMA');

    await _notifications.show(
      id: 999999,
      title: '¡Prueba de alarma!',
      body: 'El sistema de alarmas está funcionando correctamente.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'alarmas',
          'Alarmas',
          channelDescription: 'Notificaciones de alarmas',
          importance: Importance.max,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      ),
    );

    await _player.stop();

    await _player.play(
      AssetSource('sounds/alarm.mp3'),
    );

    debugPrint('Prueba de alarma ejecutada correctamente');
  }

  // Admite HH:mm y h:mm AM/PM.
  TimeOfDay _parseHora(String valor) {
    final texto = valor.trim().toUpperCase();

    final esPM = texto.contains('PM');
    final esAM = texto.contains('AM');

    final limpio = texto
        .replaceAll('AM', '')
        .replaceAll('PM', '')
        .trim();

    final partes = limpio.split(':');

    if (partes.length != 2) {
      throw FormatException('Formato de hora inválido: $valor');
    }

    var hora = int.parse(partes[0]);
    final minuto = int.parse(partes[1]);

    if (esPM && hora != 12) {
      hora += 12;
    }

    if (esAM && hora == 12) {
      hora = 0;
    }

    if (hora < 0 || hora > 23 || minuto < 0 || minuto > 59) {
      throw FormatException('Hora fuera de rango: $valor');
    }

    return TimeOfDay(hour: hora, minute: minuto);
  }

  Future<void> dispose() async {
    for (final timer in _timers.values) {
      timer.cancel();
    }

    _timers.clear();

    await _player.dispose();
  }
}

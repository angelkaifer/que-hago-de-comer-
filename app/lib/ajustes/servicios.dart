import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/data/latest.dart' as tz_datos;
import 'package:timezone/timezone.dart' as tz;

/// Ficheros de copia: compartir y elegir (Drive, correo, Archivos…).
abstract interface class Archivos {
  /// Ofrece el fichero de copia con la hoja de compartir del sistema.
  ///
  /// Args:
  ///   nombre: nombre del fichero (`.json`).
  ///   contenido: JSON de la copia.
  Future<void> compartir(String nombre, String contenido);

  /// Pide al usuario un fichero de copia.
  ///
  /// Returns:
  ///   Su contenido, o null si cancela.
  Future<String?> elegir();
}

/// Implementación con share_plus y file_picker.
class ArchivosPlataforma implements Archivos {
  /// Crea el servicio.
  const ArchivosPlataforma();

  @override
  Future<void> compartir(String nombre, String contenido) async {
    final carpeta = await getTemporaryDirectory();
    final fichero = File('${carpeta.path}/$nombre');
    await fichero.writeAsString(contenido, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(fichero.path, mimeType: 'application/json')]),
    );
  }

  @override
  Future<String?> elegir() async {
    final elegidos = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (elegidos.isEmpty) return null;
    return elegidos.single.xFile.readAsString();
  }
}

/// Recordatorio diario local, sin servidor.
abstract interface class Avisos {
  /// Programa el aviso diario a una hora.
  ///
  /// Args:
  ///   hora: hora local (0-23).
  ///   minuto: minuto (0-59).
  ///   titulo: título del aviso.
  ///   cuerpo: texto del aviso.
  ///
  /// Returns:
  ///   false si el usuario no da permiso de notificaciones.
  Future<bool> programarDiario(
    int hora,
    int minuto,
    String titulo,
    String cuerpo,
  );

  /// Quita el aviso diario.
  Future<void> cancelar();
}

/// Implementación con flutter_local_notifications y la zona del móvil.
class AvisosLocales implements Avisos {
  /// Crea el servicio.
  AvisosLocales();

  static const _id = 1;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;

  Future<void> _preparar() async {
    if (_listo) return;
    tz_datos.initializeTimeZones();
    final zona = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zona.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _listo = true;
  }

  Future<bool> _pedirPermiso() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> programarDiario(
    int hora,
    int minuto,
    String titulo,
    String cuerpo,
  ) async {
    await _preparar();
    if (!await _pedirPermiso()) return false;
    final ahora = tz.TZDateTime.now(tz.local);
    var cuando = tz.TZDateTime(
      tz.local,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    );
    if (!cuando.isAfter(ahora)) cuando = cuando.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: _id,
      title: titulo,
      body: cuerpo,
      scheduledDate: cuando,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'recordatorio_diario',
          'Recordatorio diario',
          channelDescription: 'Aviso para decidir qué cocinar',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  }

  @override
  Future<void> cancelar() async {
    await _preparar();
    await _plugin.cancel(id: _id);
  }
}

/// Ficheros de copia; las pruebas lo sustituyen.
final archivosProvider = Provider<Archivos>(
  (ref) => const ArchivosPlataforma(),
);

/// Avisos locales; las pruebas lo sustituyen.
final avisosProvider = Provider<Avisos>((ref) => AvisosLocales());

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Function(String? payload)? onNotificationTap;

  Future<void> initialize({Function(String? payload)? onTap}) async {
    onNotificationTap = onTap;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (details) {
        onNotificationTap?.call(details.payload);
      },
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> mostrarNotificacionInmediata({
    required int id,
    required String titulo,
    required String cuerpo,
    String? payload,
  }) async {
    await _plugin.show(
      id: id,
      title: titulo,
      body: cuerpo,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'pet_manager_general',
          'Pet Manager',
          channelDescription: 'Notificaciones generales de Pet Manager',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  Future<void> mostrarNotificacion({
    required int id,
    required String titulo,
    required String cuerpo,
  }) =>
      mostrarNotificacionInmediata(id: id, titulo: titulo, cuerpo: cuerpo);

  Future<void> programarAlertaDeSalud({
    required int id,
    required String mascotaNombre,
    required String descripcion,
    required DateTime fechaAlerta,
  }) async {
    final scheduledDate = tz.TZDateTime.from(fechaAlerta, tz.local);

    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id: id,
      title: '💊 Recordatorio para $mascotaNombre',
      body: descripcion,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'pet_manager_salud',
          'Recordatorios de Salud',
          channelDescription: 'Vacunas, medicamentos y citas veterinarias',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelar(int id) async {
    await _plugin.cancel(id: id);
  }

  Future<void> cancelarTodas() async {
    await _plugin.cancelAll();
  }

  Future<void> reprogramarDesdeHistorial(
      List<Map<String, dynamic>> alertas) async {
    await cancelarTodas();
    for (final alerta in alertas) {
      final proximaFecha = DateTime.parse(alerta['proxima_fecha'] as String);
      final alertDate = proximaFecha.subtract(const Duration(days: 1));
      if (alertDate.isAfter(DateTime.now())) {
        await programarAlertaDeSalud(
          id: alerta['id'].hashCode,
          mascotaNombre: alerta['mascota_nombre'] as String? ?? 'tu mascota',
          descripcion: alerta['titulo'] as String,
          fechaAlerta: alertDate,
        );
      }
    }
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

import 'notification_service.dart';

class FirebasePushService {
  static FirebasePushService? _instance;
  static FirebasePushService get instance =>
      _instance ??= FirebasePushService._();
  FirebasePushService._();

  final _messaging = FirebaseMessaging.instance;

  Future<void> initialize(BuildContext context) async {
    
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      
      await _registrarToken();

      FirebaseMessaging.onMessage.listen(_onMensajePrimerPlano);

      FirebaseMessaging.onMessageOpenedApp.listen(_onTapNotificacion);

      final mensaje = await _messaging.getInitialMessage();
      if (mensaje != null && context.mounted) {
        _navegarDesdeNotificacion(context, mensaje.data);
      }

      _messaging.onTokenRefresh.listen(_actualizarToken);
    }
  }

  Future<void> _registrarToken() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    final token = await _messaging.getToken();
    if (token == null) return;

    await Supabase.instance.client
        .from('perfiles')
        .update({'fcm_token': token})
        .eq('id', uid);
  }

  Future<void> _actualizarToken(String token) async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    await Supabase.instance.client
        .from('perfiles')
        .update({'fcm_token': token})
        .eq('id', uid);
  }

  Future<void> _onMensajePrimerPlano(RemoteMessage mensaje) async {
    final notif = mensaje.notification;
    if (notif == null) return;

    await NotificationService.instance.mostrarNotificacionInmediata(
      id: mensaje.hashCode,
      titulo: notif.title ?? 'Pet Manager',
      cuerpo: notif.body ?? '',
      payload: mensaje.data['mascota_id'],
    );
  }

  void _onTapNotificacion(RemoteMessage mensaje) {
    
    final mascotaId = mensaje.data['mascota_id'] as String?;
    if (mascotaId != null) {
      _navigatorKey.currentContext?.go('/mascotas/$mascotaId');
    }
  }

  void _navegarDesdeNotificacion(
      BuildContext context, Map<String, dynamic> data) {
    final mascotaId = data['mascota_id'] as String?;
    if (mascotaId != null) {
      context.go('/mascotas/$mascotaId');
    }
  }

  Future<void> limpiarToken() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    await Supabase.instance.client
        .from('perfiles')
        .update({'fcm_token': null})
        .eq('id', uid);
    await _messaging.deleteToken();
  }
}

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
GlobalKey<NavigatorState> get pushNavigatorKey => _navigatorKey;

@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessageHandler(RemoteMessage message) async {
  
  debugPrint('📱 Mensaje en background: ${message.notification?.title}');
}

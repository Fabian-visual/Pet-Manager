import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'app.dart';
import 'core/constants/supabase_keys.dart';
import 'firebase_options.dart';
import 'shared/services/notification_service.dart';
import 'shared/services/firebase_push_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundMessageHandler(RemoteMessage message) async {
  
  debugPrint('📱 Background message: ${message.notification?.title}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tz.initializeTimeZones();

  await initializeDateFormatting('es', null);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundMessageHandler);
  }

  try {
    await Supabase.initialize(
      url: SupabaseKeys.url,
      anonKey: SupabaseKeys.anonKey,
    );
  } catch (e) {
    debugPrint("Error inicializando Supabase: $e");
  }

  if (!kIsWeb) {
    await NotificationService.instance.initialize(
      onTap: (payload) {
        
        pushNavigatorKey.currentContext?.let((ctx) {
          if (payload != null) {
            
          }
        });
      },
    );
  }

  runApp(
    const ProviderScope(
      child: PetManagerApp(),
    ),
  );
}

extension _ObjectExt<T> on T {
  R let<R>(R Function(T) op) => op(this);
}

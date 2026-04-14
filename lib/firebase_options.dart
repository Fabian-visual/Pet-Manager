import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions solo está configurado para Android en este proyecto.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBsBU3N_qjz11jZQKVIGOuJ7nal83SkXHw',
    appId: '1:582307251249:android:8cf4c31bb10bd886564110',
    messagingSenderId: '582307251249',
    projectId: 'petmanager-fd7f3',
    storageBucket: 'petmanager-fd7f3.firebasestorage.app',
  );
}

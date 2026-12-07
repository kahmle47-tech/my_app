import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'Firebase is not configured for $defaultTargetPlatform. '
          'Run FlutterFire CLI to configure this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBVFQ3nS9TrY7WHbNEvMnGLbCHztPNKiy4',
    appId: '1:1075111669052:web:d0fb3cb095b156b5bc4239',
    messagingSenderId: '1075111669052',
    projectId: 'ahmle-81747',
    authDomain: 'ahmle-81747.firebaseapp.com',
    storageBucket: 'ahmle-81747.firebasestorage.app',
    measurementId: 'G-XR7329W2VF',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCHYMbKCnE_zQpUiOJQJfNx81IHB94mAjc',
    appId: '1:1075111669052:android:f81eddd6cef946c1bc4239',
    messagingSenderId: '1075111669052',
    projectId: 'ahmle-81747',
    storageBucket: 'ahmle-81747.firebasestorage.app',
  );
}

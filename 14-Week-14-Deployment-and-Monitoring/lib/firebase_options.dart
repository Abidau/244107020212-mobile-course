// File opsi konfigurasi Firebase bawaan untuk aplikasi Flutter
// File ini dapat digenerate otomatis menggunakan CLI: flutterfire configure
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// [DefaultFirebaseOptions] menyediakan konfigurasi platform untuk inisialisasi Firebase.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk platform ini.',
        );
    }
  }

  // Konfigurasi placeholder/template aman untuk Android
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDemoPlaceholderApiKeyForTesting123456',
    appId: '1:123456789012:android:abcdef0123456789',
    messagingSenderId: '123456789012',
    projectId: 'testing-lab-week14',
    storageBucket: 'testing-lab-week14.appspot.com',
  );

  // Konfigurasi placeholder/template aman untuk iOS
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDemoPlaceholderApiKeyForTesting123456',
    appId: '1:123456789012:ios:abcdef0123456789',
    messagingSenderId: '123456789012',
    projectId: 'testing-lab-week14',
    storageBucket: 'testing-lab-week14.appspot.com',
    iosBundleId: 'com.example.testingLab',
  );

  // Konfigurasi placeholder/template aman untuk Web
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDemoPlaceholderApiKeyForTesting123456',
    appId: '1:123456789012:web:abcdef0123456789',
    messagingSenderId: '123456789012',
    projectId: 'testing-lab-week14',
    authDomain: 'testing-lab-week14.firebaseapp.com',
    storageBucket: 'testing-lab-week14.appspot.com',
  );
}

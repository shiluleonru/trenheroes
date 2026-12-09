// Firebase config for project "trenheroes". These values identify the
// project; they are not secrets (access is controlled by Firestore rules).
// `flutterfire configure --project=trenheroes` regenerates this whole file.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('TrenHeroes runs on Android, iOS and web.');
    }
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyCrJmyTPrgbIqqzOVdL9lKFLS9AKmQTUc0',
    appId: '1:783278829174:android:c00430d93cc32d949ff957',
    messagingSenderId: '783278829174',
    projectId: 'trenheroes',
    storageBucket: 'trenheroes.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyAXY0O0tFlEnDdvrACgLvCeQFnRSwiKbKQ',
    appId: '1:783278829174:ios:17214617144067f59ff957',
    messagingSenderId: '783278829174',
    projectId: 'trenheroes',
    storageBucket: 'trenheroes.firebasestorage.app',
    iosBundleId: 'com.trenser.trenheroes',
  );

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyD0xSap46wHvKY1AvcdkuTWvySTntmlK3Y',
    appId: '1:783278829174:web:be4cc8907f803bce9ff957',
    messagingSenderId: '783278829174',
    projectId: 'trenheroes',
    authDomain: 'trenheroes.firebaseapp.com',
    storageBucket: 'trenheroes.firebasestorage.app',
    measurementId: 'G-5R0W98BMVB',
  );
}

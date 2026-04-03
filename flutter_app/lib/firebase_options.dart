import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:   return macos;
      case TargetPlatform.iOS:     return ios;
      case TargetPlatform.android: return android;
      default: return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey:            'AIzaSyAOmRHGWL8EWWLJ2DibbaomdE6oy2wgW5E',
    authDomain:        'questify-m.firebaseapp.com',
    projectId:         'questify-m',
    storageBucket:     'questify-m.firebasestorage.app',
    messagingSenderId: '1077713308007',
    appId:             '1:1077713308007:web:bc049c4c87e4f767b287c2',
  );

  static const FirebaseOptions macos   = web;
  static const FirebaseOptions ios     = web;
  static const FirebaseOptions android = web;
}
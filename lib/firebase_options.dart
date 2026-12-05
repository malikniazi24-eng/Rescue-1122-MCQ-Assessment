import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDODPTbrAwcHqdQZCBydMZ9Bx-SLyM-2Yg',
    appId: '1:455147985425:web:408f7e2d7f423885782fb0',
    messagingSenderId: '455147985425',
    projectId: 'rescue-1122-mcq-assessment',
    authDomain: 'rescue-1122-mcq-assessment.firebaseapp.com',
    storageBucket: 'rescue-1122-mcq-assessment.firebasestorage.app',
    measurementId: 'G-23KB0VT2E9',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAmTXKlCW9cSNyg00srWPox8k4wAZGKOFY',
    appId: '1:455147985425:android:ee78d9a1663a31d0782fb0',
    messagingSenderId: '455147985425',
    projectId: 'rescue-1122-mcq-assessment',
    storageBucket: 'rescue-1122-mcq-assessment.firebasestorage.app',
  );
}
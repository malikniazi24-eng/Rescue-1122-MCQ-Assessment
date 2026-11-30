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

  // Remember to replace these placeholders with your Android keys from google-services.json
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_MOBILESDK_APP_ID',
    messagingSenderId: '455147985425',
    projectId: 'rescue-1122-mcq-assessment',
    storageBucket: 'rescue-1122-mcq-assessment.firebasestorage.app',
  );
}
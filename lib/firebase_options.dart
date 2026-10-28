import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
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
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAdaUloRxAA_QU2LP5NKXew0cpqSuatiKk',
    appId: '1:337091636075:android:4a3b4f32512261f28cba2e',
    messagingSenderId: '337091636075',
    projectId: 'mties-436e6',
    storageBucket: 'mties-436e6.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAdaUloRxAA_QU2LP5NKXew0cpqSuatiKk',
    appId: '1:337091636075:android:4a3b4f32512261f28cba2e',
    messagingSenderId: '337091636075',
    projectId: 'mties-436e6',
    storageBucket: 'mties-436e6.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBFN3yRjx1_S5N2SdKUUjJb34D_Q7vsquI',
    appId: '1:337091636075:ios:f65db73bd4a4fa058cba2e',
    messagingSenderId: '337091636075',
    projectId: 'mties-436e6',
    storageBucket: 'mties-436e6.firebasestorage.app',
    iosBundleId: 'com.mti.holding',
  );
}

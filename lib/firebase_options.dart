// Firebase settings for the myhabits-cs310 project.
// These are public client keys (they only identify the project); access to
// the data is protected by Firebase Auth and the Firestore security rules.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('MyHabits is not configured for the web.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'MyHabits only supports Android and iOS.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCgLbq58FbMAf1b9cvWxa7iEyN7G1FnR3U',
    appId: '1:913134261016:android:397cd07af8d4e67be3046d',
    messagingSenderId: '913134261016',
    projectId: 'myhabits-cs310',
    storageBucket: 'myhabits-cs310.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBNgRYwILJzDbB4WBaSAss9ei7CccepcE4',
    appId: '1:913134261016:ios:3483dd39f86a74c0e3046d',
    messagingSenderId: '913134261016',
    projectId: 'myhabits-cs310',
    storageBucket: 'myhabits-cs310.firebasestorage.app',
    iosBundleId: 'edu.sabanciuniv.myhabits',
  );
}

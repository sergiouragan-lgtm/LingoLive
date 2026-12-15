import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// Supply the Firebase client configuration for the target platform with
/// --dart-define-from-file. Never embed a service account in the app.
class DefaultFirebaseOptions {
  static const currentPlatform = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: 'lingolive-ia-f5778',
    databaseURL: 'https://lingolive-ia-f5778.firebaseio.com',
    storageBucket: 'lingolive-ia-f5778.firebasestorage.app',
    authDomain: 'lingolive-ia-f5778.firebaseapp.com',
    iosBundleId: 'com.lingolive.mobile',
  );
}

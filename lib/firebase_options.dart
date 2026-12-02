// ARQUIVO PLACEHOLDER.
//
// Para conectar o app ao seu projeto Firebase, rode na raiz do projeto:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure
//
// O comando acima sobrescreve este arquivo com as chaves reais do seu projeto
// (e, no Android, também gera android/app/google-services.json).
//
// Observação: o plugin Gradle `com.google.gms.google-services` é OPCIONAL
// neste projeto, pois a inicialização usa DefaultFirebaseOptions. Só é
// necessário adicioná-lo se você quiser usar o google-services.json.
//
// Habilite no console do Firebase: Authentication (E-mail/senha), Cloud
// Firestore e Realtime Database. Publique as regras de firestore.rules e
// database.rules.json (o Storage não é usado).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static const String placeholder = 'SUBSTITUIR_';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Plataforma não configurada. Rode `flutterfire configure`.',
        );
    }
  }

  /// Verdadeiro enquanto as chaves ainda são as do placeholder.
  static bool get isPlaceholder =>
      currentPlatform.apiKey.startsWith(placeholder);

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAErARTfS84ByXdx41Wy4dEHo3IJtrOPtk',
    appId: '1:788386504447:web:ef9bb0caed20adccaeb6ca',
    messagingSenderId: '788386504447',
    projectId: 'feiramais-pi',
    authDomain: 'feiramais-pi.firebaseapp.com',
    databaseURL: 'https://feiramais-pi-default-rtdb.firebaseio.com',
    storageBucket: 'feiramais-pi.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD6MLaADh_qrGbrBHyrCWtNmP58K-iGaVE',
    appId: '1:788386504447:android:0e77e0fa1cef6739aeb6ca',
    messagingSenderId: '788386504447',
    projectId: 'feiramais-pi',
    databaseURL: 'https://feiramais-pi-default-rtdb.firebaseio.com',
    storageBucket: 'feiramais-pi.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'SUBSTITUIR_API_KEY_IOS',
    appId: 'SUBSTITUIR_APP_ID_IOS',
    messagingSenderId: 'SUBSTITUIR_SENDER_ID',
    projectId: 'SUBSTITUIR_PROJECT_ID',
    storageBucket: 'SUBSTITUIR_STORAGE_BUCKET',
    iosBundleId: 'com.example.feiramaisPi',
  );
}

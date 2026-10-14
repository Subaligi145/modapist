import 'package:firebase_core/firebase_core.dart';

/// Şimdilik yalnızca yerel emülatör ("demo-gardirop") için ayarlar.
/// Gerçek Firebase projesi açılınca `flutterfire configure` ile bu dosya
/// yeniden üretilecek.
class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = FirebaseOptions(
    apiKey: 'demo-anahtar',
    appId: '1:000000000000:web:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-gardirop',
    storageBucket: 'demo-gardirop.appspot.com',
  );
}

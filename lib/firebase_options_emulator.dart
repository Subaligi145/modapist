import 'package:firebase_core/firebase_core.dart';

/// Yerel emülatör ("demo-gardirop") ayarları. Gerçek projenin ayarları
/// `flutterfire configure` ile üretilen firebase_options.dart'tadır.
const emulatorAyarlari = FirebaseOptions(
  apiKey: 'demo-anahtar',
  appId: '1:000000000000:web:0000000000000000',
  messagingSenderId: '000000000000',
  projectId: 'demo-gardirop',
  storageBucket: 'demo-gardirop.appspot.com',
);

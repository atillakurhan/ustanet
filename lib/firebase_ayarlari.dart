import 'package:firebase_core/firebase_core.dart';

// Anahtar depoda durmaz, derlerken verilir:
//   flutter run -d chrome --dart-define=FIREBASE_API_KEY=...
// Verilmezse uygulama örnek kayıtlarla deneme modunda açılır.
const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');

bool get firebaseHazir =>
    firebaseApiKey.isNotEmpty && !firebaseApiKey.startsWith('BURAYA');

const FirebaseOptions firebaseAyarlari = FirebaseOptions(
  apiKey: firebaseApiKey,
  appId: '1:916375371191:web:569c1ffd6252e7a094fc32',
  messagingSenderId: '916375371191',
  projectId: 'ariza-takip-4c691',
  authDomain: 'ariza-takip-4c691.firebaseapp.com',
  storageBucket: 'ariza-takip-4c691.firebasestorage.app',
);

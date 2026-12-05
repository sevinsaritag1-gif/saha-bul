import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/auth/giris_screen.dart';
import 'screens/saha_listesi_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SahaBulApp());
}

class SahaBulApp extends StatelessWidget {
  const SahaBulApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Saha Bul',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      // Kullanıcı zaten giriş yapmışsa direkt ana ekrana yönlendir
      home: FirebaseAuth.instance.currentUser != null
          ? const SahaListesiScreen()
          : const GirisScreen(),
    );
  }
}

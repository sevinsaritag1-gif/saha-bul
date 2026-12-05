import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Giriş yap
  Future<String?> girisYap(String email, String sifre) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: sifre.trim(),
      );
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return 'Bu e-posta ile kayıtlı kullanıcı bulunamadı.';
      } else if (e.code == 'wrong-password') {
        return 'Şifre hatalı.';
      } else if (e.code == 'invalid-credential') {
        return 'E-posta veya şifre hatalı.';
      }
      return 'Giriş başarısız: ${e.message}';
    }
  }

  // Kayıt ol
  Future<String?> kayitOl(String isim, String email, String sifre) async {
    try {
      UserCredential sonuc = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: sifre.trim(),
      );

      await _firestore.collection('kullanicilar').doc(sonuc.user!.uid).set({
        'isim': isim.trim(),
        'email': email.trim(),
        'rol': 'kullanici',
        'favoriler': [],
      });

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return 'Bu e-posta zaten kullanılıyor.';
      } else if (e.code == 'weak-password') {
        return 'Şifre en az 6 karakter olmalıdır.';
      }
      return 'Kayıt başarısız: ${e.message}';
    }
  }

  // Çıkış yap
  Future<void> cikisYap() async {
    await _auth.signOut();
  }

  // Şifremi unuttum
  Future<String?> sifreSifirla(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        return 'Bu e-posta ile kayıtlı kullanıcı bulunamadı.';
      }
      return 'Hata: ${e.message}';
    }
  }

  // Şu anki kullanıcı
  User? get mevcutKullanici => _auth.currentUser;

  // Kullanıcının admin olup olmadığını kontrol et
  Future<bool> adminMi() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final doc = await _firestore
        .collection('kullanicilar')
        .doc(user.uid)
        .get();

    return doc.data()?['rol'] == 'admin';
  }
}

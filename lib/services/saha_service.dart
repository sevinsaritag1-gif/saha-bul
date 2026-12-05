import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/saha.dart';

class SahaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Istanbul ilceleri — eski semt-only kayitlari tanimak icin
  static const _istTR = {
    'Kadıköy', 'Beşiktaş', 'Üsküdar', 'Şişli', 'Fatih', 'Beyoğlu',
    'Maltepe', 'Kartal', 'Bakırköy', 'Sarıyer', 'Ataşehir', 'Pendik',
    'Tuzla', 'Ümraniye', 'Sultanbeyli', 'Gaziosmanpaşa', 'Bağcılar',
    'Bahçelievler', 'Güngören', 'Esenler', 'Zeytinburnu', 'Eyüpsultan',
    'Kağıthane', 'Sultangazi', 'Arnavutköy', 'Başakşehir', 'Esenyurt',
    'Avcılar', 'Büyükçekmece', 'Çatalca', 'Silivri', 'Adalar',
    'Beykoz', 'Çekmeköy', 'Şile', 'Sancaktepe', 'Küçükçekmece',
  };
  static const _istASCII = {
    'Kadikoy', 'Besiktas', 'Uskudar', 'Sisli', 'Fatih', 'Beyoglu',
    'Maltepe', 'Kartal', 'Bakirkoy', 'Sariyer', 'Atasehir', 'Pendik',
    'Tuzla', 'Umraniye', 'Sultanbeyli', 'Gaziosmanpasa', 'Bagcilar',
    'Bahcelievler', 'Gungoren', 'Esenler', 'Zeytinburnu', 'Eyupsultan',
    'Kagithane', 'Sultangazi', 'Arnavutkoy', 'Basaksehir', 'Esenyurt',
    'Avcilar', 'Buyukchekmece', 'Catalca', 'Silivri', 'Adalar',
    'Beykoz', 'Cekmekoy', 'Sile', 'Sancaktepe', 'Kucukcekmece',
  };

  // Eski (semt-only) ve yeni (sehir+ilce) kayit formatlarini normalize eder
  String _buildDupKey(Map<String, dynamic> d) {
    String sehir = (d['sehir'] as String?) ?? '';
    String ilce = (d['ilce'] as String?) ?? '';
    if (sehir.isEmpty) {
      final semt = (d['semt'] as String?) ?? '';
      final isIst = _istTR.contains(semt) || _istASCII.contains(semt);
      sehir = isIst ? 'İstanbul' : semt;
      if (ilce.isEmpty) ilce = semt;
    }
    final sporTuru = (d['sporTuru'] as String?) ?? '';
    return '${d["isim"]}__${sehir}__${ilce}__$sporTuru';
  }

  Stream<List<Saha>> sahalariGetir() {
    return _firestore.collection('sahalar').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Saha.fromMap(doc.data(), doc.id)).toList();
    });
  }

  Stream<List<Saha>> kullanicinSahalari(String kullaniciId) {
    return _firestore
        .collection('sahalar')
        .where('ekleyenKullaniciId', isEqualTo: kullaniciId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Saha.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> sahaEkle(Saha saha) async {
    await _firestore.collection('sahalar').add(saha.toMap());
  }

  Future<void> durumGuncelle(String sahaId, bool doluMu) async {
    await _firestore.collection('sahalar').doc(sahaId).update({'doluMu': doluMu});
  }

  Future<void> sahaSil(String sahaId) async {
    await _firestore.collection('sahalar').doc(sahaId).delete();
  }

  Future<void> favoriToggle(String kullaniciId, String sahaId) async {
    final docRef = _firestore.collection('kullanicilar').doc(kullaniciId);
    final doc = await docRef.get();
    final favoriler = List<String>.from(doc.data()?['favoriler'] ?? []);
    if (favoriler.contains(sahaId)) {
      favoriler.remove(sahaId);
    } else {
      favoriler.add(sahaId);
    }
    await docRef.update({'favoriler': favoriler});
  }

  Future<List<String>> favorileriGetir(String kullaniciId) async {
    final doc =
        await _firestore.collection('kullanicilar').doc(kullaniciId).get();
    return List<String>.from(doc.data()?['favoriler'] ?? []);
  }

  // Eski Firestore kayitlarini yeni sehir/ilce yapisina tasir — guncellenen sayi doner
  Future<int> eskiKayitlariGuncelle() async {
    final snapshot = await _firestore.collection('sahalar').get();
    final batch = _firestore.batch();
    int count = 0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['sehir'] == null) {
        final rawSemt = (data['semt'] as String?) ?? '';
        final isIstanbul =
            _istASCII.contains(rawSemt) || _istTR.contains(rawSemt);
        final sehir = isIstanbul ? 'İstanbul' : rawSemt;
        batch.update(doc.reference, {
          'sehir': sehir.isNotEmpty ? sehir : 'İstanbul',
          'ilce': rawSemt,
        });
        count++;
      }
    }
    await batch.commit();
    return count;
  }

  // 81 il ornek saha ekle — duplicate engeli, {'eklendi', 'mevcut'} doner
  Future<Map<String, int>> ornekSahalarEkle(String adminUid) async {
    final ornekler = [
      {'isim': 'Kadıköy Voleybol Tesisi', 'sehir': 'İstanbul', 'ilce': 'Kadıköy', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Beşiktaş Spor Kulübü Halı Saha', 'sehir': 'İstanbul', 'ilce': 'Beşiktaş', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Üsküdar Voleybol Sahası', 'sehir': 'İstanbul', 'ilce': 'Üsküdar', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Çankaya Spor Kompleksi', 'sehir': 'Ankara', 'ilce': 'Çankaya', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Keçiören Basketbol Salonu', 'sehir': 'Ankara', 'ilce': 'Keçiören', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Bornova Halı Saha', 'sehir': 'İzmir', 'ilce': 'Bornova', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Karşıyaka Tenis Kortları', 'sehir': 'İzmir', 'ilce': 'Karşıyaka', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Nilüfer Spor Tesisi', 'sehir': 'Bursa', 'ilce': 'Nilüfer', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Osmangazi Basketbol Sahası', 'sehir': 'Bursa', 'ilce': 'Osmangazi', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Muratpaşa Spor Kompleksi', 'sehir': 'Antalya', 'ilce': 'Muratpaşa', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Konyaaltı Tenis Merkezi', 'sehir': 'Antalya', 'ilce': 'Konyaaltı', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Kepez Voleybol Tesisi', 'sehir': 'Antalya', 'ilce': 'Kepez', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Seyhan Halı Saha', 'sehir': 'Adana', 'ilce': 'Seyhan', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Yüreğir Basketbol Salonu', 'sehir': 'Adana', 'ilce': 'Yüreğir', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Selçuklu Spor Tesisi', 'sehir': 'Konya', 'ilce': 'Selçuklu', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Meram Voleybol Sahası', 'sehir': 'Konya', 'ilce': 'Meram', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Şahinbey Halı Saha', 'sehir': 'Gaziantep', 'ilce': 'Şahinbey', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Şehitkamil Tenis Kortları', 'sehir': 'Gaziantep', 'ilce': 'Şehitkamil', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Mezitli Spor Kompleksi', 'sehir': 'Mersin', 'ilce': 'Mezitli', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Yenişehir Basketbol Sahası', 'sehir': 'Mersin', 'ilce': 'Yenişehir', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'İzmit Halı Saha', 'sehir': 'Kocaeli', 'ilce': 'İzmit', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Gebze Voleybol Tesisi', 'sehir': 'Kocaeli', 'ilce': 'Gebze', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Kahta Halı Saha', 'sehir': 'Adıyaman', 'ilce': 'Kahta', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Adıyaman Merkez Basketbol', 'sehir': 'Adıyaman', 'ilce': 'Merkez', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Afyon Merkez Halı Saha', 'sehir': 'Afyonkarahisar', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Sandıklı Voleybol Tesisi', 'sehir': 'Afyonkarahisar', 'ilce': 'Sandıklı', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Ağrı Merkez Halı Saha', 'sehir': 'Ağrı', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Doğubayazıt Basketbol Salonu', 'sehir': 'Ağrı', 'ilce': 'Doğubayazıt', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Aksaray Spor Tesisi', 'sehir': 'Aksaray', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ortaköy Voleybol Sahası', 'sehir': 'Aksaray', 'ilce': 'Ortaköy', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Amasya Halı Saha', 'sehir': 'Amasya', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Merzifon Tenis Kortları', 'sehir': 'Amasya', 'ilce': 'Merzifon', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Ardahan Halı Saha', 'sehir': 'Ardahan', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Göle Basketbol Tesisi', 'sehir': 'Ardahan', 'ilce': 'Göle', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Artvin Spor Sahası', 'sehir': 'Artvin', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Hopa Voleybol Sahası', 'sehir': 'Artvin', 'ilce': 'Hopa', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Efeler Spor Kompleksi', 'sehir': 'Aydın', 'ilce': 'Efeler', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kuşadası Tenis Merkezi', 'sehir': 'Aydın', 'ilce': 'Kuşadası', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Altıeylül Halı Saha', 'sehir': 'Balıkesir', 'ilce': 'Altıeylül', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Edremit Basketbol Salonu', 'sehir': 'Balıkesir', 'ilce': 'Edremit', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Bartın Merkez Halı Saha', 'sehir': 'Bartın', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ulus Voleybol Tesisi', 'sehir': 'Bartın', 'ilce': 'Ulus', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Batman Merkez Spor Tesisi', 'sehir': 'Batman', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kozluk Basketbol Sahası', 'sehir': 'Batman', 'ilce': 'Kozluk', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Bayburt Halı Saha', 'sehir': 'Bayburt', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Aydıntepe Voleybol Sahası', 'sehir': 'Bayburt', 'ilce': 'Aydıntepe', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Bilecik Spor Sahası', 'sehir': 'Bilecik', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Bozüyük Basketbol Tesisi', 'sehir': 'Bilecik', 'ilce': 'Bozüyük', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Bingöl Halı Saha', 'sehir': 'Bingöl', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Genç Voleybol Sahası', 'sehir': 'Bingöl', 'ilce': 'Genç', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Bitlis Spor Tesisi', 'sehir': 'Bitlis', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Tatvan Basketbol Salonu', 'sehir': 'Bitlis', 'ilce': 'Tatvan', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Bolu Merkez Halı Saha', 'sehir': 'Bolu', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Gerede Voleybol Tesisi', 'sehir': 'Bolu', 'ilce': 'Gerede', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Burdur Spor Kompleksi', 'sehir': 'Burdur', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Bucak Tenis Kortları', 'sehir': 'Burdur', 'ilce': 'Bucak', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Çanakkale Halı Saha', 'sehir': 'Çanakkale', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Biga Basketbol Salonu', 'sehir': 'Çanakkale', 'ilce': 'Biga', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Çankırı Spor Sahası', 'sehir': 'Çankırı', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Orta Voleybol Tesisi', 'sehir': 'Çankırı', 'ilce': 'Orta', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Çorum Halı Saha', 'sehir': 'Çorum', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Sungurlu Basketbol Sahası', 'sehir': 'Çorum', 'ilce': 'Sungurlu', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Pamukkale Spor Tesisi', 'sehir': 'Denizli', 'ilce': 'Pamukkale', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Merkezefendi Tenis Kortları', 'sehir': 'Denizli', 'ilce': 'Merkezefendi', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Bağlar Halı Saha', 'sehir': 'Diyarbakır', 'ilce': 'Bağlar', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Sur Basketbol Salonu', 'sehir': 'Diyarbakır', 'ilce': 'Sur', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Düzce Spor Kompleksi', 'sehir': 'Düzce', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Akçakoca Voleybol Sahası', 'sehir': 'Düzce', 'ilce': 'Akçakoca', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Edirne Halı Saha', 'sehir': 'Edirne', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Keşan Tenis Kortları', 'sehir': 'Edirne', 'ilce': 'Keşan', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Elazığ Merkez Spor Tesisi', 'sehir': 'Elazığ', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kovancılar Basketbol Sahası', 'sehir': 'Elazığ', 'ilce': 'Kovancılar', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Erzincan Halı Saha', 'sehir': 'Erzincan', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Refahiye Voleybol Tesisi', 'sehir': 'Erzincan', 'ilce': 'Refahiye', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Yakutiye Spor Kompleksi', 'sehir': 'Erzurum', 'ilce': 'Yakutiye', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Palandöken Basketbol Salonu', 'sehir': 'Erzurum', 'ilce': 'Palandöken', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Odunpazarı Spor Tesisi', 'sehir': 'Eskişehir', 'ilce': 'Odunpazarı', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Tepebaşı Voleybol Sahası', 'sehir': 'Eskişehir', 'ilce': 'Tepebaşı', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Giresun Halı Saha', 'sehir': 'Giresun', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Bulancak Basketbol Sahası', 'sehir': 'Giresun', 'ilce': 'Bulancak', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Gümüşhane Spor Sahası', 'sehir': 'Gümüşhane', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kelkit Voleybol Tesisi', 'sehir': 'Gümüşhane', 'ilce': 'Kelkit', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Hakkari Halı Saha', 'sehir': 'Hakkari', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Yüksekova Basketbol Salonu', 'sehir': 'Hakkari', 'ilce': 'Yüksekova', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Antakya Spor Kompleksi', 'sehir': 'Hatay', 'ilce': 'Antakya', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'İskenderun Tenis Kortları', 'sehir': 'Hatay', 'ilce': 'İskenderun', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Iğdır Halı Saha', 'sehir': 'Iğdır', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Tuzluca Basketbol Sahası', 'sehir': 'Iğdır', 'ilce': 'Tuzluca', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Isparta Spor Tesisi', 'sehir': 'Isparta', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Yalvaç Voleybol Sahası', 'sehir': 'Isparta', 'ilce': 'Yalvaç', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Dulkadiroğlu Halı Saha', 'sehir': 'Kahramanmaraş', 'ilce': 'Dulkadiroğlu', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Onikişubat Basketbol Salonu', 'sehir': 'Kahramanmaraş', 'ilce': 'Onikişubat', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Karabük Spor Sahası', 'sehir': 'Karabük', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Safranbolu Voleybol Tesisi', 'sehir': 'Karabük', 'ilce': 'Safranbolu', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Karaman Halı Saha', 'sehir': 'Karaman', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ermenek Basketbol Sahası', 'sehir': 'Karaman', 'ilce': 'Ermenek', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Kars Spor Kompleksi', 'sehir': 'Kars', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Sarıkamış Voleybol Tesisi', 'sehir': 'Kars', 'ilce': 'Sarıkamış', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Kastamonu Halı Saha', 'sehir': 'Kastamonu', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Tosya Basketbol Salonu', 'sehir': 'Kastamonu', 'ilce': 'Tosya', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Melikgazi Spor Tesisi', 'sehir': 'Kayseri', 'ilce': 'Melikgazi', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kocasinan Basketbol Sahası', 'sehir': 'Kayseri', 'ilce': 'Kocasinan', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Kilis Halı Saha', 'sehir': 'Kilis', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Musabeyli Voleybol Sahası', 'sehir': 'Kilis', 'ilce': 'Musabeyli', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Kırıkkale Spor Sahası', 'sehir': 'Kırıkkale', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Keskin Basketbol Tesisi', 'sehir': 'Kırıkkale', 'ilce': 'Keskin', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Kırklareli Halı Saha', 'sehir': 'Kırklareli', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Lüleburgaz Tenis Kortları', 'sehir': 'Kırklareli', 'ilce': 'Lüleburgaz', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Kırşehir Spor Tesisi', 'sehir': 'Kırşehir', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Mucur Voleybol Sahası', 'sehir': 'Kırşehir', 'ilce': 'Mucur', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Kütahya Halı Saha', 'sehir': 'Kütahya', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Simav Basketbol Salonu', 'sehir': 'Kütahya', 'ilce': 'Simav', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Yeşilyurt Spor Kompleksi', 'sehir': 'Malatya', 'ilce': 'Yeşilyurt', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Battalgazi Voleybol Sahası', 'sehir': 'Malatya', 'ilce': 'Battalgazi', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Şehzadeler Halı Saha', 'sehir': 'Manisa', 'ilce': 'Şehzadeler', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Soma Basketbol Salonu', 'sehir': 'Manisa', 'ilce': 'Soma', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Artuklu Spor Tesisi', 'sehir': 'Mardin', 'ilce': 'Artuklu', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kızıltepe Voleybol Sahası', 'sehir': 'Mardin', 'ilce': 'Kızıltepe', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Menteşe Halı Saha', 'sehir': 'Muğla', 'ilce': 'Menteşe', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Bodrum Tenis Merkezi', 'sehir': 'Muğla', 'ilce': 'Bodrum', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Muş Spor Sahası', 'sehir': 'Muş', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Malazgirt Basketbol Tesisi', 'sehir': 'Muş', 'ilce': 'Malazgirt', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Nevşehir Halı Saha', 'sehir': 'Nevşehir', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ürgüp Voleybol Sahası', 'sehir': 'Nevşehir', 'ilce': 'Ürgüp', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Niğde Spor Tesisi', 'sehir': 'Niğde', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Bor Basketbol Salonu', 'sehir': 'Niğde', 'ilce': 'Bor', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Altınordu Halı Saha', 'sehir': 'Ordu', 'ilce': 'Altınordu', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ünye Voleybol Tesisi', 'sehir': 'Ordu', 'ilce': 'Ünye', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Osmaniye Spor Kompleksi', 'sehir': 'Osmaniye', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kadirli Basketbol Sahası', 'sehir': 'Osmaniye', 'ilce': 'Kadirli', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Rize Halı Saha', 'sehir': 'Rize', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ardeşen Voleybol Tesisi', 'sehir': 'Rize', 'ilce': 'Ardeşen', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Adapazarı Spor Tesisi', 'sehir': 'Sakarya', 'ilce': 'Adapazarı', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Serdivan Basketbol Salonu', 'sehir': 'Sakarya', 'ilce': 'Serdivan', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Atakum Halı Saha', 'sehir': 'Samsun', 'ilce': 'Atakum', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'İlkadım Voleybol Sahası', 'sehir': 'Samsun', 'ilce': 'İlkadım', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Siirt Spor Sahası', 'sehir': 'Siirt', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Kurtalan Basketbol Tesisi', 'sehir': 'Siirt', 'ilce': 'Kurtalan', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Sinop Halı Saha', 'sehir': 'Sinop', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Boyabat Voleybol Sahası', 'sehir': 'Sinop', 'ilce': 'Boyabat', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Sivas Spor Tesisi', 'sehir': 'Sivas', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Gemerek Basketbol Salonu', 'sehir': 'Sivas', 'ilce': 'Gemerek', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Eyyübiye Halı Saha', 'sehir': 'Şanlıurfa', 'ilce': 'Eyyübiye', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Haliliye Voleybol Sahası', 'sehir': 'Şanlıurfa', 'ilce': 'Haliliye', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Cizre Spor Kompleksi', 'sehir': 'Şırnak', 'ilce': 'Cizre', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'İdil Basketbol Sahası', 'sehir': 'Şırnak', 'ilce': 'İdil', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Süleymanpaşa Halı Saha', 'sehir': 'Tekirdağ', 'ilce': 'Süleymanpaşa', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Çorlu Voleybol Tesisi', 'sehir': 'Tekirdağ', 'ilce': 'Çorlu', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Tokat Spor Sahası', 'sehir': 'Tokat', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Erbaa Basketbol Salonu', 'sehir': 'Tokat', 'ilce': 'Erbaa', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Ortahisar Halı Saha', 'sehir': 'Trabzon', 'ilce': 'Ortahisar', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Akçaabat Voleybol Sahası', 'sehir': 'Trabzon', 'ilce': 'Akçaabat', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'Tunceli Spor Tesisi', 'sehir': 'Tunceli', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Pertek Basketbol Sahası', 'sehir': 'Tunceli', 'ilce': 'Pertek', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Uşak Halı Saha', 'sehir': 'Uşak', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Eşme Voleybol Tesisi', 'sehir': 'Uşak', 'ilce': 'Eşme', 'sporTuru': 'Voleybol', 'fiyat': null},
      {'isim': 'İpekyolu Spor Kompleksi', 'sehir': 'Van', 'ilce': 'İpekyolu', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Tuşba Basketbol Sahası', 'sehir': 'Van', 'ilce': 'Tuşba', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Yalova Halı Saha', 'sehir': 'Yalova', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Çınarcık Tenis Kortları', 'sehir': 'Yalova', 'ilce': 'Çınarcık', 'sporTuru': 'Tenis', 'fiyat': null},
      {'isim': 'Yozgat Spor Sahası', 'sehir': 'Yozgat', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Sorgun Basketbol Tesisi', 'sehir': 'Yozgat', 'ilce': 'Sorgun', 'sporTuru': 'Basketbol', 'fiyat': null},
      {'isim': 'Zonguldak Halı Saha', 'sehir': 'Zonguldak', 'ilce': 'Merkez', 'sporTuru': 'Futbol', 'fiyat': null},
      {'isim': 'Ereğli Voleybol Sahası', 'sehir': 'Zonguldak', 'ilce': 'Ereğli', 'sporTuru': 'Voleybol', 'fiyat': null},
    ];

    final existing = await _firestore.collection('sahalar').get();
    final existingKeys = existing.docs.map((doc) => _buildDupKey(doc.data())).toSet();

    final batch = _firestore.batch();
    int added = 0;
    int skipped = 0;
    for (final ornek in ornekler) {
      final key = '${ornek['isim']}__${ornek['sehir']}__${ornek['ilce']}__${ornek['sporTuru']}';
      if (!existingKeys.contains(key)) {
        final ref = _firestore.collection('sahalar').doc();
        batch.set(ref, {
          'isim': ornek['isim'],
          'sehir': ornek['sehir'],
          'ilce': ornek['ilce'],
          'sporTuru': ornek['sporTuru'],
          'doluMu': false,
          'ekleyenKullaniciId': adminUid,
          'adres': '',
          'telefon': '',
          'fiyat': ornek['fiyat'],
          'calismaBaslangic': '08:00',
          'calismaBitis': '22:00',
        });
        added++;
      } else {
        skipped++;
      }
    }
    if (added > 0) await batch.commit();
    return {'eklendi': added, 'mevcut': skipped};
  }

  // Firestore'daki duplicate sahalari temizler — sadece admin kullanmali
  // Kriter: isim + sehir + ilce + sporTuru kombinasyonu ayni olan kayitlar
  // Gercek kullanici kayitlari (adres/telefon dolu) korunur
  Future<int> duplicateleriTemizle() async {
    final snapshot = await _firestore.collection('sahalar').get();
    final Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>> groups = {};
    for (final doc in snapshot.docs) {
      final key = _buildDupKey(doc.data());
      groups.putIfAbsent(key, () => []).add(doc);
    }

    final batch = _firestore.batch();
    int deleted = 0;

    for (final group in groups.values) {
      if (group.length <= 1) continue;
      // Gercek veri iceren kaydi one al (adres veya telefon dolu)
      group.sort((a, b) {
        final aReal = ((a.data()['adres'] as String?) ?? '').isNotEmpty ||
                      ((a.data()['telefon'] as String?) ?? '').isNotEmpty;
        final bReal = ((b.data()['adres'] as String?) ?? '').isNotEmpty ||
                      ((b.data()['telefon'] as String?) ?? '').isNotEmpty;
        if (aReal && !bReal) return -1;
        if (!aReal && bReal) return 1;
        return 0;
      });
      // Ilkini koru, digerlerini sil
      for (int i = 1; i < group.length; i++) {
        batch.delete(group[i].reference);
        deleted++;
      }
    }

    if (deleted > 0) await batch.commit();
    return deleted;
  }

  // Duplicate kayitlari RAPOR EDER — hicbir sey silmez
  // Her grup: {'key', 'kayitlar': List<Map>} biciminde doner
  // Her kayit: {'id', 'ekleyen', 'adres', 'telefon', 'eskiFormat', 'onerilen': 'koru'/'sil'}
  // Ornek kayit tespiti:
  // ornekSahalarEkle() her ornek kayda su degerleri yazar:
  //   adres: '', telefon: '', calismaBaslangic: '08:00', calismaBitis: '22:00'
  //   ekleyenKullaniciId: adminUid (dolu!) => uid tek basina ayirt etmez
  // Gercek kullanici kaydi belirteci: adres VEYA telefon dolu.
  // Belirsiz: adres+telefon bos ama calisma saatleri farkli.
  // Kesin ornek: adres+telefon bos VE saat 08:00-22:00.
  String _kayitOnerisi(Map<String, dynamic> kayit) {
    final adres = kayit['adres'] as String;
    final telefon = kayit['telefon'] as String;
    if (adres.isNotEmpty || telefon.isNotEmpty) return 'koru';
    final bas = kayit['calismaBaslangic'] as String;
    final bit = kayit['calismaBitis'] as String;
    if (bas == '08:00' && bit == '22:00') return 'sil';
    return 'incele';
  }

  Future<List<Map<String, dynamic>>> duplicateleriRaporla() async {
    final snapshot = await _firestore.collection('sahalar').get();
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final doc in snapshot.docs) {
      final d = doc.data();
      final key = _buildDupKey(d);
      final sehir = (d['sehir'] as String?) ?? '';
      final ilce = (d['ilce'] as String?) ?? '';
      final semt = (d['semt'] as String?) ?? '';
      final eskiFormat = sehir.isEmpty && semt.isNotEmpty;
      groups.putIfAbsent(key, () => []).add({
        'id': doc.id,
        'isim': (d['isim'] as String?) ?? '',
        'sehir': sehir.isEmpty ? semt : sehir,
        'ilce': ilce.isEmpty ? semt : ilce,
        'sporTuru': (d['sporTuru'] as String?) ?? '',
        'ekleyen': (d['ekleyenKullaniciId'] as String?) ?? '',
        'adres': (d['adres'] as String?) ?? '',
        'telefon': (d['telefon'] as String?) ?? '',
        'calismaBaslangic': (d['calismaBaslangic'] as String?) ?? '',
        'calismaBitis': (d['calismaBitis'] as String?) ?? '',
        'eskiFormat': eskiFormat,
      });
    }

    final List<Map<String, dynamic>> rapor = [];
    for (final entry in groups.entries) {
      if (entry.value.length <= 1) continue;

      // Her kayda bireysel oneri ata
      final kayitlar = entry.value.map((k) {
        return Map<String, dynamic>.from(k)
          ..['onerilen'] = _kayitOnerisi(k);
      }).toList();

      // Guvenlik kurali: birden fazla 'koru' onerilen kayit varsa
      // hicbirini otomatik silme — manuel inceleme iste
      final koruSayisi = kayitlar.where((k) => k['onerilen'] == 'koru').length;
      if (koruSayisi >= 2) {
        for (final k in kayitlar) {
          k['onerilen'] = 'manuel-inceleme';
        }
      }

      // Oneriye gore sirala: koru/manuel-inceleme > incele > sil
      kayitlar.sort((a, b) {
        const siralama = {'koru': 0, 'manuel-inceleme': 0, 'incele': 1, 'sil': 2};
        final aS = siralama[a['onerilen']] ?? 3;
        final bS = siralama[b['onerilen']] ?? 3;
        return aS.compareTo(bS);
      });

      rapor.add({'key': entry.key, 'kayitlar': kayitlar});
    }
    rapor.sort((a, b) => (a['key'] as String).compareTo(b['key'] as String));
    return rapor;
  }
}

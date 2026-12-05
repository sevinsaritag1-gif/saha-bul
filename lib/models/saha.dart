class Saha {
  final String id;
  final String isim;
  final String sehir;
  final String semt; // ilçe
  final String sporTuru;
  final bool doluMu;
  final String ekleyenKullaniciId;
  final String adres;
  final String telefon;
  final double? fiyat;
  final String calismaBaslangic;
  final String calismaBitis;

  // Bilinen İstanbul ilçeleri — eski kayıtları otomatik tanımak için
  static const _istanbulIlceleri = {
    'Kadıköy', 'Beşiktaş', 'Üsküdar', 'Şişli', 'Fatih',
    'Beyoğlu', 'Maltepe', 'Kartal', 'Bakırköy', 'Sarıyer',
    'Ataşehir', 'Pendik', 'Tuzla', 'Ümraniye', 'Sultanbeyli',
    'Gaziosmanpaşa', 'Bağcılar', 'Bahçelievler', 'Güngören',
    'Esenler', 'Zeytinburnu', 'Eyüpsultan', 'Kağıthane',
    'Sultangazi', 'Arnavutköy', 'Başakşehir', 'Esenyurt',
    'Avcılar', 'Büyükçekmece', 'Çatalca',
    'Silivri', 'Adalar', 'Beykoz', 'Çekmeköy', 'Şile',
    'Sancaktepe', 'Küçükçekmece',
  };

  Saha({
    required this.id,
    required this.isim,
    required this.sehir,
    this.semt = '',
    required this.sporTuru,
    required this.doluMu,
    required this.ekleyenKullaniciId,
    this.adres = '',
    this.telefon = '',
    this.fiyat,
    this.calismaBaslangic = '08:00',
    this.calismaBitis = '22:00',
  });

  factory Saha.fromMap(Map<String, dynamic> map, String id) {
    final rawSemt = (map['semt'] as String?) ?? '';
    String sehir = (map['sehir'] as String?) ?? '';
    String ilce = (map['ilce'] as String?) ?? '';

    // Geriye dönük uyumluluk: eski kayıtlarda sadece 'semt' alanı var
    if (sehir.isEmpty && rawSemt.isNotEmpty) {
      if (_istanbulIlceleri.contains(rawSemt)) {
        // Bilinen İstanbul ilçesi → sehir=İstanbul, ilce=rawSemt
        sehir = 'İstanbul';
        if (ilce.isEmpty) ilce = rawSemt;
      } else {
        // Bilinmeyen → şehir olarak kabul et
        sehir = rawSemt;
      }
    }

    return Saha(
      id: id,
      isim: map['isim'] ?? '',
      sehir: sehir.isNotEmpty ? sehir : 'İstanbul',
      semt: ilce,
      sporTuru: map['sporTuru'] ?? 'Futbol',
      doluMu: map['doluMu'] ?? false,
      ekleyenKullaniciId: map['ekleyenKullaniciId'] ?? '',
      adres: map['adres'] ?? '',
      telefon: map['telefon'] ?? '',
      fiyat: map['fiyat'] != null ? (map['fiyat'] as num).toDouble() : null,
      calismaBaslangic: map['calismaBaslangic'] ?? '08:00',
      calismaBitis: map['calismaBitis'] ?? '22:00',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isim': isim,
      'sehir': sehir,
      'ilce': semt,
      'sporTuru': sporTuru,
      'doluMu': doluMu,
      'ekleyenKullaniciId': ekleyenKullaniciId,
      'adres': adres,
      'telefon': telefon,
      'fiyat': fiyat,
      'calismaBaslangic': calismaBaslangic,
      'calismaBitis': calismaBitis,
    };
  }
}

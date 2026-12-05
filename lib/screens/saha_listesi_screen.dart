import 'package:flutter/material.dart';
import '../services/saha_service.dart';
import '../models/saha.dart';
import '../widgets/saha_kart.dart';
import 'saha_ekle_screen.dart';
import 'profil_screen.dart';
import 'saha_detay_screen.dart';
import '../services/auth_service.dart';

class SahaListesiScreen extends StatefulWidget {
  const SahaListesiScreen({super.key});

  @override
  State<SahaListesiScreen> createState() => _SahaListesiScreenState();
}

class _SahaListesiScreenState extends State<SahaListesiScreen> {
  final SahaService _sahaService = SahaService();
  final AuthService _authService = AuthService();

  static const String _tumSehir = 'Tüm Şehirler';
  String _secilenSehir = _tumSehir;
  String _secilenSpor = 'Tumu';
  String _secilenDurum = 'Tumu';
  String _aramaMetni = '';
  bool _adminMi = false;

  @override
  void initState() {
    super.initState();
    _adminKontrol();
  }

  Future<void> _adminKontrol() async {
    final sonuc = await _authService.adminMi();
    if (mounted) setState(() => _adminMi = sonuc);
  }

  // 81 il — dropdown key (Firestore'daki gercek sehir degerleriyle norm karsilastirma yapilir)
  static const List<String> _sehirler = [
    'Tüm Şehirler',
    'Adana','Adıyaman','Afyonkarahisar','Ağrı',
    'Aksaray','Amasya','Ankara','Antalya','Ardahan',
    'Artvin','Aydın','Balıkesir','Bartın','Batman',
    'Bayburt','Bilecik','Bingöl','Bitlis','Bolu',
    'Burdur','Bursa','Çanakkale','Çankırı','Çorum',
    'Denizli','Diyarbakır','Düzce','Edirne','Elazığ',
    'Erzincan','Erzurum','Eskişehir','Gaziantep','Giresun',
    'Gümüşhane','Hakkari','Hatay','Iğdır','Isparta',
    'İstanbul','İzmir','Kahramanmaraş','Karabük','Karaman',
    'Kars','Kastamonu','Kayseri','Kilis','Kırıkkale',
    'Kırklareli','Kırşehir','Kocaeli','Konya','Kütahya',
    'Malatya','Manisa','Mardin','Mersin','Muğla',
    'Muş','Nevşehir','Niğde','Ordu','Osmaniye',
    'Rize','Sakarya','Samsun','Siirt','Sinop',
    'Sivas','Şanlıurfa','Şırnak','Tekirdağ','Tokat',
    'Trabzon','Tunceli','Uşak','Van','Yalova',
    'Yozgat','Zonguldak',
  ];

  static const List<String> _sporlar = [
    'Tumu','Futbol','Basketbol','Voleybol','Tenis',
  ];

  // Buyuk Turkce harfleri toLowerCase() ONCESINDE degistir — kritik!
  String _norm(String s) {
    return s
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('Ç', 'c')
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  List<Saha> _filtrele(List<Saha> sahalar) {
    final arama = _norm(_aramaMetni);
    return sahalar.where((s) {
      final sehirUyuyor = _secilenSehir == _tumSehir ||
          _norm(s.sehir) == _norm(_secilenSehir);
      final sporUyuyor =
          _secilenSpor == 'Tumu' || s.sporTuru == _secilenSpor;
      final aramaUyuyor = arama.isEmpty ||
          _norm(s.isim).contains(arama) ||
          _norm(s.sehir).contains(arama) ||
          _norm(s.semt).contains(arama) ||
          _norm(s.sporTuru).contains(arama);
      final durumUyuyor = _secilenDurum == 'Tumu' ||
          (_secilenDurum == 'BOS' && !s.doluMu) ||
          (_secilenDurum == 'DOLU' && s.doluMu);
      return sehirUyuyor && sporUyuyor && aramaUyuyor && durumUyuyor;
    }).toList();
  }

  Widget _sporChipleri() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: _sporlar.length,
        itemBuilder: (context, index) {
          final item = _sporlar[index];
          final aktif = item == _secilenSpor;
          return GestureDetector(
            onTap: () => setState(() => _secilenSpor = item),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: aktif ? Colors.green : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green),
              ),
              child: Center(
                child: Text(
                  item,
                  style: TextStyle(
                    color: aktif ? Colors.white : Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _durumChipleri() {
    final List<Map<String, String>> durumlar = [
      {'key': 'Tumu', 'label': 'Tümü'},
      {'key': 'BOS', 'label': '🟢 Boş'},
      {'key': 'DOLU', 'label': '🔴 Dolu'},
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: durumlar.map((d) {
          final secili = _secilenDurum == d['key'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(d['label']!),
              selected: secili,
              onSelected: (_) =>
                  setState(() => _secilenDurum = d['key']!),
              selectedColor: d['key'] == 'BOS'
                  ? Colors.green.withValues(alpha: 0.2)
                  : d['key'] == 'DOLU'
                      ? Colors.red.withValues(alpha: 0.2)
                      : Colors.blue.withValues(alpha: 0.2),
              checkmarkColor: d['key'] == 'BOS'
                  ? Colors.green
                  : d['key'] == 'DOLU'
                      ? Colors.red
                      : Colors.blue,
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saha Bul'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Arama cubugu
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              onChanged: (val) => setState(() => _aramaMetni = val),
              decoration: InputDecoration(
                hintText: 'Saha, sehir veya ilce ara...',
                prefixIcon: const Icon(Icons.search, color: Colors.green),
                suffixIcon: _aramaMetni.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () => setState(() => _aramaMetni = ''),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.green),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
            ),
          ),
          // Sehir dropdown
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: DropdownButtonFormField<String>(
              initialValue: _secilenSehir,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.green),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.green),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.green, width: 2),
                ),
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.location_city,
                    color: Colors.green, size: 20),
              ),
              style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w500),
              dropdownColor: Colors.white,
              items: _sehirler.map((key) {
                return DropdownMenuItem<String>(
                  value: key,
                  child: Text(
                    key,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: key == _tumSehir
                          ? Colors.green
                          : Colors.black87,
                      fontWeight: key == _tumSehir
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _secilenSehir = val);
              },
            ),
          ),
          // Spor turu chip listesi
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _sporChipleri(),
          ),
          const SizedBox(height: 2),
          _durumChipleri(),
          // Aktif sehir filtresi ozeti
          if (_secilenSehir != _tumSehir)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.filter_alt, size: 14, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    '$_secilenSehir secili',
                    style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _secilenSehir = _tumSehir),
                    child: const Text('Temizle',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
          // Saha listesi
          Expanded(
            child: StreamBuilder<List<Saha>>(
              stream: _sahaService.sahalariGetir(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'Henuz saha eklenmemis.\nIlk sahayı sen ekle!',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final sahalar = _filtrele(snapshot.data!);

                if (sahalar.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off,
                            size: 48, color: Colors.grey),
                        const SizedBox(height: 8),
                        Text(
                          _secilenSehir != _tumSehir
                              ? '$_secilenSehir içinde saha bulunamadı.'
                              : 'Kriterlere uygun saha bulunamadı.',
                          style: const TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        '\${sahalar.length} saha bulundu',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: sahalar.length,
                        itemBuilder: (context, index) {
                          return SahaKart(
                            saha: sahalar[index],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    SahaDetayScreen(saha: sahalar[index]),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _adminMi
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SahaEkleScreen()),
              ),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

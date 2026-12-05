import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/saha_service.dart';
import '../models/saha.dart';

class SahaEkleScreen extends StatefulWidget {
  const SahaEkleScreen({super.key});

  @override
  State<SahaEkleScreen> createState() => _SahaEkleScreenState();
}

class _SahaEkleScreenState extends State<SahaEkleScreen> {
  final _isimController = TextEditingController();
  final _ilceController = TextEditingController();
  final _adresController = TextEditingController();
  final _telefonController = TextEditingController();
  final _sahaService = SahaService();
  bool _yukleniyor = false;

  String _secilenSehir = 'İstanbul';
  String _secilenSpor = 'Futbol';
  String _secilenBaslangic = '08:00';
  String _secilenBitis = '22:00';

  final List<String> _sehirler = [
    'Adana', 'Adıyaman', 'Afyonkarahisar', 'Ağrı', 'Amasya',
    'Ankara', 'Antalya', 'Artvin', 'Aydın', 'Balıkesir',
    'Bilecik', 'Bingöl', 'Bitlis', 'Bolu', 'Burdur',
    'Bursa', 'Çanakkale', 'Çankırı', 'Çorum', 'Denizli',
    'Diyarbakır', 'Edirne', 'Elazığ', 'Erzincan', 'Erzurum',
    'Eskişehir', 'Gaziantep', 'Giresun', 'Gümüşhane', 'Hakkari',
    'Hatay', 'Isparta', 'Mersin', 'İstanbul', 'İzmir',
    'Kars', 'Kastamonu', 'Kayseri', 'Kırklareli', 'Kırşehir',
    'Kocaeli', 'Konya', 'Kütahya', 'Malatya', 'Manisa',
    'Kahramanmaraş', 'Mardin', 'Muğla', 'Muş', 'Nevşehir',
    'Niğde', 'Ordu', 'Rize', 'Sakarya', 'Samsun',
    'Siirt', 'Sinop', 'Sivas', 'Tekirdağ', 'Tokat',
    'Trabzon', 'Tunceli', 'Şanlıurfa', 'Uşak', 'Van',
    'Yozgat', 'Zonguldak', 'Aksaray', 'Bayburt', 'Karaman',
    'Kırıkkale', 'Batman', 'Şırnak', 'Bartın', 'Ardahan',
    'Iğdır', 'Yalova', 'Karabük', 'Kilis', 'Osmaniye', 'Düzce',
  ];

  final List<String> _sporlar = [
    'Futbol', 'Basketbol', 'Voleybol', 'Tenis',
  ];

  final List<String> _saatler = [
    '06:00', '07:00', '08:00', '09:00', '10:00', '11:00',
    '12:00', '13:00', '14:00', '15:00', '16:00', '17:00',
    '18:00', '19:00', '20:00', '21:00', '22:00', '23:00', '00:00',
  ];

  @override
  void dispose() {
    _isimController.dispose();
    _ilceController.dispose();
    _adresController.dispose();
    _telefonController.dispose();
    super.dispose();
  }

  Future<void> _sahaEkle() async {
    if (_isimController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Saha adı boş olamaz!'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _yukleniyor = true);

    final kullaniciId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final yeniSaha = Saha(
      id: '',
      isim: _isimController.text.trim(),
      sehir: _secilenSehir,
      semt: _ilceController.text.trim(),
      sporTuru: _secilenSpor,
      doluMu: false,
      ekleyenKullaniciId: kullaniciId,
      adres: _adresController.text.trim(),
      telefon: _telefonController.text.trim(),
      fiyat: null,
      calismaBaslangic: _secilenBaslangic,
      calismaBitis: _secilenBitis,
    );

    await _sahaService.sahaEkle(yeniSaha);

    setState(() => _yukleniyor = false);

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saha Ekle'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Saha Adı',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _isimController,
              decoration: const InputDecoration(
                hintText: 'Örn: Merkez Halı Saha',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Şehir',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _secilenSehir,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              items: _sehirler.map((sehir) {
                return DropdownMenuItem(value: sehir, child: Text(sehir));
              }).toList(),
              onChanged: (val) => setState(() => _secilenSehir = val!),
            ),
            const SizedBox(height: 24),
            const Text('İlçe (opsiyonel)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _ilceController,
              decoration: const InputDecoration(
                hintText: 'Örn: Kadıköy',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Spor Türü',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _secilenSpor,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              items: _sporlar.map((spor) {
                return DropdownMenuItem(value: spor, child: Text(spor));
              }).toList(),
              onChanged: (val) => setState(() => _secilenSpor = val!),
            ),
            const SizedBox(height: 24),
            const Text('Adres (opsiyonel)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _adresController,
              decoration: const InputDecoration(
                hintText: 'Sokak, mahalle vb.',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Telefon (opsiyonel)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _telefonController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: '0212 000 00 00',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Açılış Saati',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _secilenBaslangic,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: _saatler.map((s) {
                          return DropdownMenuItem(value: s, child: Text(s));
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _secilenBaslangic = val!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kapanış Saati',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _secilenBitis,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        items: _saatler.map((s) {
                          return DropdownMenuItem(value: s, child: Text(s));
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _secilenBitis = val!),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _yukleniyor ? null : _sahaEkle,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _yukleniyor
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Sahayı Kaydet',
                        style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

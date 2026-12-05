import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../models/saha.dart';
import '../services/saha_service.dart';

class SahaDetayScreen extends StatefulWidget {
  final Saha saha;
  const SahaDetayScreen({super.key, required this.saha});

  @override
  State<SahaDetayScreen> createState() => _SahaDetayScreenState();
}

class _SahaDetayScreenState extends State<SahaDetayScreen> {
  final SahaService _sahaService = SahaService();
  final AuthService _authService = AuthService();
  bool _yukleniyor = false;
  bool _siliniyor = false;
  bool _adminMi = false;
  bool _favoriYukleniyor = false;
  bool _favoriMi = false;
  late bool _doluMu;
  String? _kullaniciId;

  @override
  void initState() {
    super.initState();
    _doluMu = widget.saha.doluMu;
    _kullaniciId = FirebaseAuth.instance.currentUser?.uid;
    _adminKontrol();
    _favoriKontrol();
  }

  Future<void> _adminKontrol() async {
    final sonuc = await _authService.adminMi();
    if (mounted) setState(() => _adminMi = sonuc);
  }

  Future<void> _favoriKontrol() async {
    if (_kullaniciId == null) return;
    final favoriler = await _sahaService.favorileriGetir(_kullaniciId!);
    setState(() => _favoriMi = favoriler.contains(widget.saha.id));
  }

  Future<void> _durumDegistir() async {
    setState(() => _yukleniyor = true);
    await _sahaService.durumGuncelle(widget.saha.id, !_doluMu);
    setState(() {
      _doluMu = !_doluMu;
      _yukleniyor = false;
    });
  }

  Future<void> _favoriToggle() async {
    if (_kullaniciId == null) return;
    setState(() => _favoriYukleniyor = true);
    await _sahaService.favoriToggle(_kullaniciId!, widget.saha.id);
    setState(() {
      _favoriMi = !_favoriMi;
      _favoriYukleniyor = false;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_favoriMi ? 'Favorilere eklendi!' : 'Favorilerden çıkarıldı.'),
        duration: const Duration(seconds: 1),
        backgroundColor: _favoriMi ? Colors.green : Colors.grey,
      ),
    );
  }

  Future<void> _sahaSil() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sahayı Sil'),
        content: Text('${widget.saha.isim} sahası silinecek. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (onay != true) return;

    setState(() => _siliniyor = true);
    await _sahaService.sahaSil(widget.saha.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.saha.isim),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          // Favori butonu — tüm kullanıcılar
          _favoriYukleniyor
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  ),
                )
              : IconButton(
                  icon: Icon(
                    _favoriMi ? Icons.favorite : Icons.favorite_border,
                  ),
                  color: _favoriMi ? Colors.red[200] : Colors.white,
                  onPressed: _favoriToggle,
                  tooltip: _favoriMi
                      ? 'Favorilerden çıkar'
                      : 'Favorilere ekle',
                ),
          // Silme butonu — sadece admin
          if (_adminMi)
            IconButton(
              icon: _siliniyor
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline),
              onPressed: _siliniyor ? null : _sahaSil,
              tooltip: 'Sahayı Sil',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Durum kartı
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _doluMu ? Colors.red[50] : Colors.green[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _doluMu ? Colors.red : Colors.green,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _doluMu ? Icons.cancel : Icons.check_circle,
                    size: 64,
                    color: _doluMu ? Colors.red : Colors.green,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _doluMu ? 'DOLU' : 'BOŞ',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: _doluMu ? Colors.red : Colors.green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _doluMu
                        ? 'Bu saha şu an dolu'
                        : 'Bu saha şu an boş',
                    style: TextStyle(
                      color: _doluMu
                          ? Colors.red[700]
                          : Colors.green[700],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Saha bilgileri
            _bilgiSatiri(Icons.location_city, 'Şehir', widget.saha.sehir),
            const SizedBox(height: 12),
            if (widget.saha.semt.isNotEmpty) ...[
              _bilgiSatiri(Icons.location_on, 'İlçe', widget.saha.semt),
              const SizedBox(height: 12),
            ],
            _bilgiSatiri(
                Icons.sports, 'Spor Türü', widget.saha.sporTuru),
            if (widget.saha.adres.isNotEmpty) ...[
              const SizedBox(height: 12),
              _bilgiSatiri(Icons.map, 'Adres', widget.saha.adres),
            ],
            if (widget.saha.telefon.isNotEmpty) ...[
              const SizedBox(height: 12),
              _bilgiSatiri(
                  Icons.phone, 'Telefon', widget.saha.telefon),
            ],
            
            const SizedBox(height: 12),
            _bilgiSatiri(
              Icons.access_time,
              'Çalışma Saatleri',
              '${widget.saha.calismaBaslangic} - ${widget.saha.calismaBitis}',
            ),
            if (widget.saha.fiyat != null) ...[
              const SizedBox(height: 12),
              _bilgiSatiri(
                Icons.attach_money,
                'Fiyat',
                '₺${widget.saha.fiyat!.toStringAsFixed(0)}/saat',
              ),
            ],
            // Admin: durum değiştirme butonu
            if (_adminMi) ...[
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _yukleniyor ? null : _durumDegistir,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _doluMu ? Colors.green : Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _yukleniyor
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Icon(_doluMu
                          ? Icons.check_circle
                          : Icons.cancel),
                  label: Text(
                    _doluMu
                        ? 'Boş Olarak İşaretle'
                        : 'Dolu Olarak İşaretle',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bilgiSatiri(IconData ikon, String baslik, String deger) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: Colors.green),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(baslik,
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 12)),
              Text(deger,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }
}

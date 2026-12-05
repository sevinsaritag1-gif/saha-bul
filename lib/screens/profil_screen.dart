import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/saha_service.dart';
import '../models/saha.dart';
import '../widgets/saha_kart.dart';
import 'saha_detay_screen.dart';
import 'admin_sahalar_screen.dart';
import 'auth/giris_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;
  bool _adminMi = false;
  bool _rolBekleniyor = true; // TabController length belirlenene kadar bekle
  final SahaService _sahaService = SahaService();

  @override
  void initState() {
    super.initState();
    _adminKontrol();
  }

  Future<void> _adminKontrol() async {
    final sonuc = await AuthService().adminMi();
    if (mounted) {
      setState(() {
        _adminMi = sonuc;
        _rolBekleniyor = false;
        // Her kullanici icin TabController olustur (Favorilerim + Sahalarim)
        _tabController = TabController(length: 2, vsync: this);
      });
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _kullaniciBilgileriniGetir() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return {'isim': '', 'email': '', 'uid': '', 'favoriler': []};
    }

    final doc = await FirebaseFirestore.instance
        .collection('kullanicilar')
        .doc(user.uid)
        .get();

    return {
      'isim': doc.data()?['isim'] ?? 'Kullanıcı',
      'email': user.email ?? '',
      'uid': user.uid,
      'favoriler':
          List<String>.from(doc.data()?['favoriler'] ?? []),
    };
  }

  // ── Duplicate Raporu UI helpers ─────────────────────────────────────────

  Widget _dupEtiket(String yazi, Color renk, Color arkaplan) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: arkaplan,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(yazi,
          style: TextStyle(
              color: renk, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  Widget _dupDetayRow(String etiket, String deger) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text('$etiket:',
                style: const TextStyle(color: Colors.grey, fontSize: 10)),
          ),
          Expanded(
            child: Text(deger,
                style: const TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }

  Widget _dupGrupKart(Map<String, dynamic> grup, int grupNo, BuildContext dialogCtx) {
    final kayitlar = grup['kayitlar'] as List;
    final ilk = kayitlar.first as Map;
    final koruSayisi =
        kayitlar.where((k) => (k as Map)['onerilen'] == 'koru').length;
    final silSayisi =
        kayitlar.where((k) => (k as Map)['onerilen'] == 'sil').length;
    final inceleSayisi =
        kayitlar.where((k) => (k as Map)['onerilen'] == 'incele').length;
    final manuelSayisi =
        kayitlar.where((k) => (k as Map)['onerilen'] == 'manuel-inceleme').length;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ExpansionTile(
        tilePadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        childrenPadding:
            const EdgeInsets.fromLTRB(12, 0, 12, 12),
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: Colors.deepOrange.shade100,
          child: Text('$grupNo',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepOrange)),
        ),
        title: Text('${ilk["isim"]}',
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                '${ilk["sehir"]} / ${ilk["ilce"]}  ·  ${ilk["sporTuru"]}',
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 11)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: [
                _dupEtiket('${kayitlar.length} kayit',
                    Colors.grey.shade700, Colors.grey.shade100),
                if (koruSayisi > 0)
                  _dupEtiket('✓ $koruSayisi korunacak',
                      Colors.green.shade700, Colors.green.shade50),
                if (silSayisi > 0)
                  _dupEtiket('✕ $silSayisi silinecek',
                      Colors.red.shade700, Colors.red.shade50),
                if (inceleSayisi > 0)
                  _dupEtiket('! $inceleSayisi incele',
                      Colors.orange.shade700, Colors.orange.shade50),
                if (manuelSayisi > 0)
                  _dupEtiket('!! manuel',
                      Colors.purple.shade700, Colors.purple.shade50),
              ],
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          const SizedBox(height: 8),
          ...List.generate(kayitlar.length, (ki) {
            final m = kayitlar[ki] as Map;
            final onerilen = m['onerilen'] as String;
            final adres = m['adres'] as String;
            final telefon = m['telefon'] as String;
            final ekleyen = m['ekleyen'] as String;
            final bas = m['calismaBaslangic'] as String;
            final bit = m['calismaBitis'] as String;
            final eskiFormat = m['eskiFormat'] as bool;
            final docId = m['id'] as String;
            final adresDolu = adres.isNotEmpty || telefon.isNotEmpty;
            final saatOrnek = bas == '08:00' && bit == '22:00';
            final durum = adresDolu
                ? 'Gercek kullanici (adres/tel dolu)'
                : saatOrnek
                    ? 'Ornek/demo (adres+tel bos, saat 08-22)'
                    : 'Belirsiz (adres+tel bos, saat farkli)';

            Color oneriRengi;
            String oneriYazi;
            switch (onerilen) {
              case 'koru':
                oneriRengi = Colors.green;
                oneriYazi = '✓ KORU';
                break;
              case 'sil':
                oneriRengi = Colors.red;
                oneriYazi = '✕ SIL';
                break;
              case 'incele':
                oneriRengi = Colors.orange;
                oneriYazi = '! INCELE';
                break;
              case 'manuel-inceleme':
                oneriRengi = Colors.purple;
                oneriYazi = '!! MANUEL';
                break;
              default:
                oneriRengi = Colors.grey;
                oneriYazi = onerilen;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Kayit ${ki + 1}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: oneriRengi.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: oneriRengi.withValues(alpha: 0.5)),
                        ),
                        child: Text(oneriYazi,
                            style: TextStyle(
                                color: oneriRengi,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _dupDetayRow('Doc ID',
                      '${docId.substring(0, docId.length > 12 ? 12 : docId.length)}...'),
                  _dupDetayRow('ekleyenUID',
                      ekleyen.isEmpty
                          ? '(bos)'
                          : '${ekleyen.substring(0, ekleyen.length > 12 ? 12 : ekleyen.length)}...'),
                  _dupDetayRow('Adres', adres.isEmpty ? '(bos)' : adres),
                  _dupDetayRow(
                      'Telefon', telefon.isEmpty ? '(bos)' : telefon),
                  _dupDetayRow('Calisma', '$bas - $bit'),
                  _dupDetayRow('Format',
                      eskiFormat ? 'eski(semt-only)' : 'yeni(sehir+ilce)'),
                  _dupDetayRow('Durum', durum),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _gosterDuplikateRaporu(
      BuildContext ctx, List<Map<String, dynamic>> rapor) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Baslik
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.deepOrange,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.content_copy,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Duplicate Saha Raporu',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(dialogCtx),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 20),
                    ),
                  ],
                ),
              ),
              // Bilgi kutusu
              Container(
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.blue.shade700, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Bu rapor yalnizca duplicate kayitlari tespit eder ve temizlik onerisi olusturur. Otomatik silme islemi yapilmaz.',
                        style: TextStyle(
                            color: Colors.blue.shade800, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
              // Ozet sayac
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    Text('Sistemde ',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12)),
                    Text('${rapor.length}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.deepOrange)),
                    Text(' duplicate grup tespit edildi.',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ),
              // Grup kartlari
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: List.generate(
                      rapor.length,
                      (gi) => _dupGrupKart(rapor[gi], gi + 1, dialogCtx),
                    ),
                  ),
                ),
              ),
              // Alt uyari
              Container(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.orange.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber,
                        color: Colors.orange.shade700, size: 14),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                          '⚠ Henuz hicbir Firestore kaydi silinmedi.',
                          style: TextStyle(
                              color: Colors.deepOrange,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
              // Kapat butonu
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogCtx),
                    child: const Text('Kapat'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Favoriler içeriği ───────────────────────────────────────────────────
  // Hem admin Favoriler tabında hem normal kullanıcı için kullanılır.

  Widget _favorilerTabWidget(List<String> favoriler) {
    if (favoriler.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 48, color: Colors.grey),
            SizedBox(height: 8),
            Text('Henüz favori eklemedin.', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 4),
            Text('Saha detayında ♥ butonuna bas.', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }
    return StreamBuilder<List<Saha>>(
      stream: SahaService().sahalariGetir(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final tumSahalar = snapshot.data ?? [];
        final favoriSahalar = tumSahalar.where((s) => favoriler.contains(s.id)).toList();
        if (favoriSahalar.isEmpty) {
          return const Center(
            child: Text('Favori sahaların silinmiş olabilir.', style: TextStyle(color: Colors.grey)),
          );
        }
        return ListView.builder(
          itemCount: favoriSahalar.length,
          itemBuilder: (context, index) {
            return SahaKart(
              saha: favoriSahalar[index],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SahaDetayScreen(saha: favoriSahalar[index])),
              ),
            );
          },
        );
      },
    );
  }

  // ── Sahalarım tab içeriği (admin için) ─────────────────────────────────

  Widget _sahalarimTabWidget(String uid) {
    if (uid.isEmpty) {
      return const Center(child: Text('Giris yapilamadi.'));
    }
    return StreamBuilder<List<Saha>>(
      stream: SahaService().kullanicinSahalari(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final sahalar = snapshot.data ?? [];
        if (sahalar.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_location_alt_outlined, size: 48, color: Colors.grey),
                SizedBox(height: 8),
                Text('Henüz saha eklemedin.', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.builder(
          itemCount: sahalar.length,
          itemBuilder: (context, index) {
            return SahaKart(
              saha: sahalar[index],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SahaDetayScreen(saha: sahalar[index]),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── Yeni UI yardımcıları ────────────────────────────────────────────────

  Widget _profilKarti(BuildContext context, String isim, String email) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.green,
            child: Text(
              isim.isNotEmpty ? isim[0].toUpperCase() : 'K',
              style: const TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isim,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  overflow: TextOverflow.ellipsis,
                ),
                if (_adminMi) ...[
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(
                      'Yönetici',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await AuthService().cikisYap();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const GirisScreen()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout, size: 16, color: Colors.red),
            label: const Text('Çıkış', style: TextStyle(color: Colors.red, fontSize: 13)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adminEylemTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String baslik,
    required String aciklama,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    aciklama,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 18),
          ],
        ),
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Profilim'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: _tabController != null
            ? TabBar(
                controller: _tabController!,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.green[100],
                indicatorColor: Colors.white,
                tabs: const [
                  Tab(icon: Icon(Icons.favorite), text: 'Favorilerim'),
                  Tab(icon: Icon(Icons.add_location_alt), text: 'Sahalarım'),
                ],
              )
            : null,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _kullaniciBilgileriniGetir(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final isim =
              snapshot.data?['isim'] as String? ?? 'Kullanıcı';
          final email =
              snapshot.data?['email'] as String? ?? '';
          final uid = snapshot.data?['uid'] as String? ?? '';
          final favoriler =
              snapshot.data?['favoriler'] as List<String>? ?? [];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Profil Kartı ──────────────────────────────────────
              _profilKarti(context, isim, email),
              const Divider(height: 1),

              // ── 2. YÖNETİCİ PANELİ (sadece admin) ───────────────────
              if (_adminMi) ...[
                // Bölüm başlığı
                Container(
                  color: const Color(0xFFF5F7FA),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings_outlined,
                          size: 13, color: Colors.grey.shade500),
                      const SizedBox(width: 5),
                      Text(
                        'YÖNETİCİ PANELİ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade500,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                // Eylem kartları
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 📊 Saha Yönetimi
                      _adminEylemTile(
                        context,
                        icon: Icons.sports_soccer,
                        iconColor: Colors.green,
                        baslik: 'Saha Yönetimi',
                        aciklama: 'Saha verilerini görüntüle ve yönet',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSahalarScreen())),
                      ),
                      Divider(height: 1, indent: 68, color: Colors.grey.shade100),
                      // 🔍 Duplicate Kontrolü
                      _adminEylemTile(
                        context,
                        icon: Icons.search,
                        iconColor: Colors.deepOrange,
                        baslik: 'Duplicate Kontrolü',
                        aciklama: 'Tekrarlanan saha kayıtlarını incele',
                        onTap: () async {
                          try {
                            final rapor =
                                await _sahaService.duplicateleriRaporla();
                            if (!context.mounted) return;
                            if (rapor.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Duplicate kayit bulunamadi.'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              return;
                            }
                            _gosterDuplikateRaporu(context, rapor);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text('Hata: $e'),
                                  backgroundColor: Colors.red),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // ── 3. Tab içerikleri ─────────────────────────────────────
              if (_rolBekleniyor)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_tabController != null)
                Expanded(
                  child: TabBarView(
                    controller: _tabController!,
                    children: [
                      _favorilerTabWidget(favoriler),
                      _sahalarimTabWidget(uid),
                    ],
                  ),
                )
              else
                Expanded(child: _favorilerTabWidget(favoriler)),
            ],
          );
        },
      ),
    );
  }
}

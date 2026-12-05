import 'package:flutter/material.dart';
import '../models/saha.dart';
import '../services/saha_service.dart';
import '../services/auth_service.dart';
import 'saha_ekle_screen.dart';
import 'saha_detay_screen.dart';

class AdminSahalarScreen extends StatefulWidget {
  const AdminSahalarScreen({super.key});

  @override
  State<AdminSahalarScreen> createState() => _AdminSahalarScreenState();
}

class _AdminSahalarScreenState extends State<AdminSahalarScreen> {
  final SahaService _sahaService = SahaService();
  final AuthService _authService = AuthService();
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

  Future<void> _durumToggle(Saha saha) async {
    await _sahaService.durumGuncelle(saha.id, !saha.doluMu);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saha.doluMu
              ? '${saha.isim} → Boş olarak işaretlendi'
              : '${saha.isim} → Dolu olarak işaretlendi',
        ),
        backgroundColor: saha.doluMu ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _sahaSil(Saha saha) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sahayı Sil'),
        content: Text(
            '"${saha.isim}" sahası kalıcı olarak silinecek. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (onay != true) return;
    await _sahaService.sahaSil(saha.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Saha silindi.'),
        backgroundColor: Colors.grey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Saha Yönetimi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<Saha>>(
        stream: _sahaService.sahalariGetir(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.error_outline, size: 48, color: Colors.red),
                    SizedBox(height: 12),
                    Text(
                      'Sahalar yüklenirken hata oluştu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final sahalar = snapshot.data ?? [];

          if (sahalar.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.sports_soccer,
                        size: 64, color: Colors.green.shade200),
                    const SizedBox(height: 16),
                    const Text(
                      'Henüz saha eklenmemiş.',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sağ alttaki + butonuna basarak\nilk sahayı ekleyebilirsin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final bosCount = sahalar.where((s) => !s.doluMu).length;
          final doluCount = sahalar.where((s) => s.doluMu).length;

          return Column(
            children: [
              // Özet satırı
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ozetKutu('${sahalar.length}', 'Toplam', Colors.blue),
                    _dikey(),
                    _ozetKutu('$bosCount', 'Boş', Colors.green),
                    _dikey(),
                    _ozetKutu('$doluCount', 'Dolu', Colors.red),
                  ],
                ),
              ),
              // Liste
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                  itemCount: sahalar.length,
                  itemBuilder: (context, index) {
                    return _SahaYonetimKarti(
                      saha: sahalar[index],
                      adminMi: _adminMi,
                      onDurumToggle: () => _durumToggle(sahalar[index]),
                      onSil: () => _sahaSil(sahalar[index]),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SahaEkleScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Saha Ekle'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _ozetKutu(String sayi, String etiket, Color renk) {
    return Column(
      children: [
        Text(sayi,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: renk)),
        const SizedBox(height: 2),
        Text(etiket,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _dikey() {
    return Container(height: 32, width: 1, color: Colors.grey.shade200);
  }
}

// ─────────────────────────────────────────────────────────────
// Saha yönetim kartı widget'ı
// ─────────────────────────────────────────────────────────────
class _SahaYonetimKarti extends StatelessWidget {
  final Saha saha;
  final bool adminMi;
  final VoidCallback onDurumToggle;
  final VoidCallback onSil;
  final VoidCallback onTap;

  const _SahaYonetimKarti({
    required this.saha,
    required this.adminMi,
    required this.onDurumToggle,
    required this.onSil,
    required this.onTap,
  });

  IconData _sporIkonu(String spor) {
    switch (spor) {
      case 'Basketbol':
        return Icons.sports_basketball;
      case 'Voleybol':
        return Icons.sports_volleyball;
      case 'Tenis':
        return Icons.sports_tennis;
      default:
        return Icons.sports_soccer;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Spor ikonu
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _sporIkonu(saha.sporTuru),
                  color: Colors.green,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              // Bilgiler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saha.isim,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      saha.semt.isNotEmpty
                          ? '${saha.sehir} · ${saha.semt}'
                          : saha.sehir,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: saha.doluMu
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: saha.doluMu
                                  ? Colors.red.shade200
                                  : Colors.green.shade300,
                            ),
                          ),
                          child: Text(
                            saha.doluMu ? 'DOLU' : 'BOŞ',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color:
                                  saha.doluMu ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          saha.sporTuru,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Popup menü
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                onSelected: (val) {
                  if (val == 'durum') onDurumToggle();
                  if (val == 'sil') onSil();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'durum',
                    child: Row(
                      children: [
                        Icon(
                          saha.doluMu
                              ? Icons.check_circle_outline
                              : Icons.cancel_outlined,
                          color: saha.doluMu ? Colors.green : Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(saha.doluMu
                            ? 'Boş Olarak İşaretle'
                            : 'Dolu Olarak İşaretle'),
                      ],
                    ),
                  ),
                  if (adminMi)
                    PopupMenuItem(
                      value: 'sil',
                      child: Row(
                        children: const [
                          Icon(Icons.delete_outline,
                              color: Colors.red, size: 18),
                          SizedBox(width: 8),
                          Text('Sahayı Sil',
                              style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

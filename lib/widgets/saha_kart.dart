import 'package:flutter/material.dart';
import '../models/saha.dart';

class SahaKart extends StatelessWidget {
  final Saha saha;
  final VoidCallback onTap;

  const SahaKart({super.key, required this.saha, required this.onTap});

  IconData _sporIkonu(String sporTuru) {
    switch (sporTuru) {
      case 'Futbol':
        return Icons.sports_soccer;
      case 'Basketbol':
        return Icons.sports_basketball;
      case 'Voleybol':
        return Icons.sports_volleyball;
      case 'Tenis':
        return Icons.sports_tennis;
      default:
        return Icons.sports;
    }
  }

  Color _sporRengi(String sporTuru) {
    switch (sporTuru) {
      case 'Futbol':
        return Colors.green;
      case 'Basketbol':
        return Colors.orange;
      case 'Voleybol':
        return Colors.blue;
      case 'Tenis':
        return Colors.yellow[700]!;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final konum = saha.semt.isNotEmpty
        ? '${saha.sehir} / ${saha.semt}'
        : saha.sehir;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor:
              _sporRengi(saha.sporTuru).withValues(alpha: 0.15),
          child: Icon(
            _sporIkonu(saha.sporTuru),
            color: _sporRengi(saha.sporTuru),
          ),
        ),
        title: Text(
          saha.isim,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, size: 13, color: Colors.grey),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(konum,
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 4),
                Text('• ${saha.sporTuru}',
                    style:
                        const TextStyle(fontSize: 13, color: Colors.grey)),
              ],
            ),
            Text(
                saha.fiyat != null
                    ? '₺${saha.fiyat!.toStringAsFixed(0)}/saat'
                    : 'Ücretsiz',
                style: TextStyle(
                    fontSize: 12,
                    color: saha.fiyat != null
                        ? Colors.orange.shade700
                        : Colors.green),
              ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: saha.doluMu ? Colors.red : Colors.green,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            saha.doluMu ? 'DOLU' : 'BOŞ',
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12),
          ),
        ),
      ),
    );
  }
}

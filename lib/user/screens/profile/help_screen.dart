import 'package:flutter/material.dart';

import 'package:campku/shared/theme/app_theme.dart';
import 'package:campku/shared/widgets/curved_layout.dart';

/// Halaman bantuan: panduan singkat memakai CampKu.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _items = [
    (
      'Cara memesan tenda',
      'Pilih destinasi di Beranda, buka camp dan tipe tenda yang tersedia, '
          'tentukan tanggal check-in dan jumlah malam, lalu lanjut ke '
          'pembayaran.'
    ),
    (
      'Cara membayar',
      'Transfer sesuai total harga lewat DANA ke nomor yang tertera di '
          'halaman Pembayaran, lalu unggah foto bukti transfer dan tekan '
          'Kirim & Bayar. Bank Sumut dan QRIS belum tersedia.'
    ),
    (
      'Status booking',
      'Buka tab Tiket. Status Menunggu berarti bukti sedang diperiksa admin, '
          'Disetujui berarti tiket sah, dan Ditolak berarti bukti perlu '
          'dikirim ulang lewat booking baru.'
    ),
    (
      'Stok tenda',
      'Stok dihitung per tanggal. Jika tenda habis pada tanggal pilihanmu, '
          'coba tanggal lain atau tipe tenda lain.'
    ),
    (
      'Favorit',
      'Ketuk ikon hati pada destinasi untuk menyimpannya. Daftarnya tersimpan '
          'di akunmu dan tampil di tab Favorit.'
    ),
    (
      'Asisten CampKu',
      'Ketuk tombol chat di Beranda, lalu tulis jumlah orang, budget, dan '
          'tujuan, misalnya "5 orang budget 1 juta", untuk dicarikan tenda '
          'yang cocok.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CurvedListView(
        title: 'Bantuan',
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          for (final (title, body) in _items) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(color: kTextMuted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

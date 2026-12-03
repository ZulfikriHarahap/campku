import 'package:flutter/material.dart';

import 'package:campku/shared/theme/app_theme.dart';
import 'package:campku/shared/widgets/curved_layout.dart';

/// Halaman tentang aplikasi CampKu.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CurvedListView(
        title: 'Tentang aplikasi',
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kBorder),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CampKu',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                ),
                SizedBox(height: 4),
                Text('Versi 1.0.0', style: TextStyle(color: kTextMuted)),
                SizedBox(height: 12),
                Text(
                  'CampKu adalah aplikasi pemesanan tenda camping di '
                  'destinasi alam Sumatera Utara seperti gunung, danau, '
                  'sungai, hutan, dan air terjun. Pengguna dapat melihat '
                  'destinasi, memesan tenda, membayar lewat unggah bukti '
                  'transfer, dan memantau tiketnya.',
                  style: TextStyle(height: 1.45),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _Section(
            title: 'Fitur utama',
            lines: [
              'Jelajah destinasi per kategori dan pencarian',
              'Pesan tenda dengan stok per tanggal',
              'Pembayaran lewat DANA dengan bukti transfer',
              'Persetujuan booking oleh admin',
              'Favorit tersimpan di akun',
              'Asisten CampKu untuk rekomendasi tenda',
            ],
          ),
          const SizedBox(height: 16),
          const _Section(
            title: 'Teknologi',
            lines: [
              'Flutter dan Material 3',
              'Firebase Authentication dan Cloud Firestore',
              'Gemini lewat Firebase AI Logic',
            ],
          ),
          const SizedBox(height: 16),
          const _Section(
            title: 'Pengembang',
            lines: ['Proyek mata kuliah Pemrograman Mobile, Semester 5'],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: TextStyle(color: kPrimary)),
                  Expanded(child: Text(line)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

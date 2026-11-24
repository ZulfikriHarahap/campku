import 'package:flutter_test/flutter_test.dart';

import 'package:campku/data/camp_data.dart';
import 'package:campku/data/destinations_data.dart';
import 'package:campku/data/tent_data.dart';
import 'package:campku/services/chatbot_service.dart';

String _ask(String message) => ChatbotService.buildReply(
      message,
      destinations: kDestinations,
      camps: kCamps,
      tents: kTentTypes,
    );

void main() {
  group('ChatbotService', () {
    test('rekomendasi 5 orang budget 1000000', () {
      final r = _ask(
        'saya dan teman saya 5 orang memiliki budget 1000000 ke mana saya cocoknya',
      );
      expect(r, contains('5 orang'));
      expect(r, contains('Rp 1.000.000'));
      // Tenda 6 orang termurah: Camp Jaridan, Gunung Sibayak (Rp 180.000).
      expect(r, contains('Gunung Sibayak'));
      expect(r, contains('Rp 180.000/malam'));
      expect(r, contains('muat **5 malam**'));
      // Dua tenda termurah: keluarga 4 + dome 2 di Binanga Bolon (Rp 150.000).
      expect(r, contains('Air Terjun Binanga Bolon'));
      expect(r, contains('Rp 150.000/malam'));
      expect(r, contains('dua kali booking'));
    });

    test('budget ditulis "1 juta" dan "1.000.000" sama hasilnya', () {
      final a = _ask('5 orang budget 1 juta');
      final b = _ask('5 orang budget Rp 1.000.000');
      expect(a, contains('Rp 1.000.000'));
      expect(b, contains('Rp 1.000.000'));
    });

    test('jumlah malam disebut: tampilkan total harga', () {
      final r = _ask('6 orang 2 malam budget 500rb');
      expect(r, contains('2 malam'));
      expect(r, contains('total Rp 360.000'));
    });

    test('budget terlalu kecil: beri tahu minimal budget', () {
      final r = _ask('5 orang budget 50000');
      expect(r, contains('belum ada pilihan'));
      expect(r, contains('minimal'));
    });

    test('hanya budget: tanyakan jumlah orang', () {
      expect(_ask('budget 1 juta'), contains('Berapa'));
    });

    test('teman dihitung ditambah diri sendiri', () {
      expect(_ask('saya dan 3 teman'), contains('4 orang'));
    });

    test('pertanyaan umum dijawab dari kata kunci', () {
      expect(_ask('gimana cara pesan tenda?'), contains('Booking Tenda'));
      expect(_ask('bayarnya gimana'), contains('bukti transfer'));
      expect(_ask('booking saya belum disetujui'), contains('Menunggu'));
      expect(_ask('cara simpan favorit'), contains('hati'));
    });

    test('harga menampilkan rentang dari data', () {
      final r = _ask('berapa harga tendanya');
      expect(r, contains('Rp 55.000'));
      expect(r, contains('Rp 220.000'));
    });

    test('di luar topik memakai jawaban cadangan', () {
      expect(_ask('presiden indonesia siapa'), kBotFallback);
      expect(_ask('   '), kBotFallback);
    });
  });
}

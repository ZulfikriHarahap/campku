import 'package:flutter_test/flutter_test.dart';

import 'test_data.dart';

import 'package:campku/shared/data/destinations_data.dart';
import 'package:campku/user/services/ai_intent_service.dart';
import 'package:campku/user/services/chatbot_service.dart';

String _ask(String message, [ChatbotSession? session]) =>
    ChatbotService.buildReply(
      message,
      session: session,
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

    test('rekomendasi gunung tidak menampilkan kategori lain', () {
      final r = _ask('rekomendasi gunung untuk 5 orang budget 1 juta');
      expect(r, contains('kategori **Gunung**'));
      expect(r, contains('Gunung Sibayak'));
      expect(r, contains('Gunung Sinabung'));
      expect(r, isNot(contains('Danau')));
      expect(r, isNot(contains('Sungai')));
      expect(r, isNot(contains('Air Terjun')));
      expect(r, isNot(contains('Hutan')));
    });

    test('rekomendasi danau hanya menampilkan danau', () {
      final r = _ask('cocok danau mana ya 4 orang budget 500rb');
      expect(r, contains('kategori **Danau**'));
      expect(r, contains('Danau'));
      expect(r, isNot(contains('Gunung')));
    });

    test('kategori tanpa jumlah orang: daftar destinasi lalu tanya jumlah', () {
      final r = _ask('rekomendasi gunung dong');
      expect(r, contains('Gunung Sibayak'));
      expect(r, contains('tenda mulai'));
      expect(r, contains('berapa orang'));
      expect(r, isNot(contains('Danau')));
    });

    test('destinasi tanpa tenda tetap tampil di daftar kategori', () {
      final r = ChatbotService.buildReply(
        'rekomendasi gunung',
        destinations: [
          ...kDestinations,
          const Destination(
            slug: 'baru',
            name: 'Gunung Baru',
            category: 'Gunung',
            description: '',
          ),
        ],
        camps: kCamps,
        tents: kTentTypes,
      );
      expect(r, contains('Gunung Baru'));
      expect(r, contains('belum ada tenda tersedia'));
    });

    test('percakapan berlanjut: kategori dan budget diingat', () {
      final s = ChatbotSession();
      final first = _ask('saya mau pergi ke danau dengan budget 100000', s);
      expect(first, contains('Rp 100.000'));
      expect(first, contains('Danau'));
      expect(first, contains('orang'));

      final second = _ask('1 orang saja', s);
      expect(second, contains('1 orang'));
      expect(second, contains('kategori **Danau**'));
      expect(second, contains('Rp 100.000'));
      expect(second, isNot(contains('Gunung')));
      expect(second, isNot(contains('Sungai')));
    });

    test('permintaan lengkap baru tidak mewarisi kategori lama', () {
      final s = ChatbotSession();
      _ask('rekomendasi gunung', s);
      // Kalimat ini sudah lengkap (orang + budget) tanpa menyebut kategori,
      // jadi semua kategori dihitung lagi.
      final r = _ask('4 orang budget 500rb', s);
      expect(r, isNot(contains('kategori')));
      expect(s.categories, isEmpty);
    });

    test('reset menghapus ingatan', () {
      final s = ChatbotSession();
      _ask('danau budget 100000', s);
      expect(_ask('mulai ulang', s), contains('dari awal'));
      expect(s.budget, isNull);
      expect(s.categories, isEmpty);
    });

    test('"saya mau pergi ke danau" dipahami sebagai tujuan, bukan kategori', () {
      final s = ChatbotSession();
      final first = _ask('saya mau pergi ke danau', s);
      expect(first, contains('Destinasi **Danau**'));
      expect(first, contains('berapa orang'));
      expect(first, isNot(contains('lima kategori')));

      // Hanya menyebut "danau" juga dianggap tujuan.
      expect(_ask('danau', ChatbotSession()), contains('Destinasi **Danau**'));

      // Lanjutan: kategori Danau tetap diingat.
      final next = _ask('4 orang', s);
      expect(next, contains('4 orang'));
      expect(next, contains('kategori **Danau**'));
      expect(next, isNot(contains('Gunung')));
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

    test('sapaan dijawab, pertanyaan cara booking/bayar tidak lagi', () {
      expect(_ask('halo'), contains('asisten CampKu'));
      expect(_ask('cara bayar'), kBotFallback);
      expect(_ask('gimana cara booking'), kBotFallback);
    });

    test('di luar topik memakai jawaban cadangan', () {
      expect(_ask('presiden indonesia siapa'), kBotFallback);
      expect(_ask('   '), kBotFallback);
    });
  });

  group('ChatbotService + AI (Gemini diganti pemalsu)', () {
    Future<String> askAi(
      String message,
      IntentFetcher fetch, [
      ChatbotSession? session,
    ]) =>
        ChatbotService.buildReplyAsync(
          message,
          session: session,
          fetch: fetch,
          destinations: kDestinations,
          camps: kCamps,
          tents: kTentTypes,
        );

    test('aturan sudah paham: AI tidak dipanggil', () async {
      var calls = 0;
      final r = await askAi('5 orang budget 1 juta', (_) async {
        calls++;
        return null;
      });
      expect(r, contains('Gunung Sibayak'));
      expect(calls, 0);
    });

    test('kalimat bebas: AI menerjemahkan, kode yang menghitung', () async {
      final r = await askAi(
        'tolong carikan tempat buat lima orang bawa satu juta',
        (_) async =>
            '{"intent":"rekomendasi","people":5,"budget":1000000,"categories":[]}',
      );
      expect(r, contains('5 orang'));
      expect(r, contains('Rp 1.000.000'));
      expect(r, contains('Gunung Sibayak'));
    });

    test('AI menyebut kategori: hanya kategori itu', () async {
      final r = await askAi(
        'kami lima orang mau ke danau, bawa seratus ribu',
        (_) async =>
            '{"intent":"rekomendasi","people":5,"budget":100000,"categories":["Danau"]}',
      );
      expect(r, contains('kategori **Danau**'));
      expect(r, isNot(contains('Gunung')));
    });

    test('kategori tanpa angka dalam huruf: AI tidak dipanggil', () async {
      var calls = 0;
      final r = await askAi('saya mau pergi ke danau', (_) async {
        calls++;
        return null;
      });
      expect(r, contains('Danau Toba'));
      expect(calls, 0);
    });

    test('kategori dengan angka huruf tetapi AI gagal: daftar kategori', () async {
      final r = await askAi('lima orang mau ke danau', (_) async => null);
      expect(r, contains('Danau Toba'));
    });

    test('AI gagal, JSON rusak, atau di luar topik: jawaban cadangan', () async {
      expect(await askAi('xyz abc', (_) async => null), kBotFallback);
      expect(await askAi('xyz abc', (_) async => 'bukan json'), kBotFallback);
      expect(
        await askAi('xyz abc', (_) async => throw Exception('offline')),
        kBotFallback,
      );
      expect(
        await askAi(
          'xyz abc',
          (_) async => '{"intent":"lainnya","categories":[]}',
        ),
        kBotFallback,
      );
    });

    test('nilai tidak masuk akal dari AI dibuang', () {
      final i = AiIntent.parse(
        '{"intent":"rekomendasi","people":-3,"budget":0,"nights":9999,'
        '"categories":["Pantai","Danau"]}',
      );
      expect(i, isNotNull);
      expect(i!.people, isNull);
      expect(i.budget, isNull);
      expect(i.nights, isNull);
      expect(i.categories, {'Danau'});
      expect(AiIntent.parse('{"intent":"hack"}'), isNull);
    });
  });
}

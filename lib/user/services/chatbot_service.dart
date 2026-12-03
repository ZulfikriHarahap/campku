import 'package:campku/shared/data/booking_data.dart';
import 'package:campku/shared/data/camp_data.dart';
import 'package:campku/shared/data/destinations_data.dart';
import 'package:campku/shared/data/tent_data.dart';
import 'package:campku/user/services/ai_intent_service.dart';
import 'package:campku/shared/services/camp_service.dart';
import 'package:campku/shared/services/destination_service.dart';
import 'package:campku/shared/services/tent_service.dart';

/// Chatbot CampKu untuk **rekomendasi tenda**: aturan lebih dulu, Gemini
/// sebagai cadangan.
///
/// Alurnya (lihat [replyAsync]):
/// 1. **Aturan** (pola angka dan kata kategori) mencoba menjawab dulu. Cepat,
///    gratis, dan bekerja tanpa internet.
/// 2. Jika aturan tidak paham, pesan dikirim ke **Gemini** (Firebase AI Logic)
///    yang hanya menerjemahkan kalimat menjadi data (jumlah orang, budget,
///    malam, kategori). Contoh: "lima orang bawa satu juta".
/// 3. Hasil dari AI dihitung oleh kode yang sama dengan jalur aturan, dari
///    data Firestore. AI tidak pernah menulis jawaban atau harga sendiri.
///
/// Jika AI gagal (offline, kuota habis, waktu habis), pengguna mendapat
/// jawaban cadangan biasa.
///
/// Teks balasan boleh memakai `**tebal**`.
class ChatbotService {
  ChatbotService._();

  /// Membalas [message] memakai data yang sedang dimuat aplikasi.
  static String reply(String message, {ChatbotSession? session}) => buildReply(
        message,
        session: session,
        destinations: DestinationService.instance.all,
        camps: CampService.instance.all,
        tents: TentService.instance.all,
      );

  /// Seperti [reply], tetapi jika aturan tidak paham, pesan dibaca oleh AI.
  /// Dipakai oleh layar chat.
  static Future<String> replyAsync(String message,
          {ChatbotSession? session}) =>
      buildReplyAsync(
        message,
        session: session,
        destinations: DestinationService.instance.all,
        camps: CampService.instance.all,
        tents: TentService.instance.all,
      );

  /// Versi [replyAsync] dengan data dan pemanggil AI dari luar (untuk tes).
  /// [fetch] kosong = memakai Gemini sungguhan.
  static Future<String> buildReplyAsync(
    String message, {
    ChatbotSession? session,
    IntentFetcher? fetch,
    required List<Destination> destinations,
    required List<Camp> camps,
    required List<TentType> tents,
  }) async {
    final s = session ?? ChatbotSession();
    final byRules = buildReply(
      message,
      session: s,
      destinations: destinations,
      camps: camps,
      tents: tents,
    );
    if (byRules != kBotFallback) return byRules;

    // Aturan tidak paham: minta AI membaca maksudnya.
    final fetcher = fetch ?? AiIntentService.fetch;
    String? raw;
    try {
      raw = await fetcher(message);
    } catch (_) {
      return byRules;
    }
    final intent = AiIntent.parse(raw);
    if (intent == null) return byRules;

    if (intent.intent != 'rekomendasi') return byRules;
    return _mergeAndRecommend(
      s,
      people: intent.people,
      budget: intent.budget,
      nights: intent.nights,
      categories: intent.categories,
      destinations: destinations,
      camps: camps,
      tents: tents,
    );
  }

  /// Sama seperti [reply], tetapi datanya diberikan dari luar (untuk tes).
  static String buildReply(
    String message, {
    ChatbotSession? session,
    required List<Destination> destinations,
    required List<Camp> camps,
    required List<TentType> tents,
  }) {
    final s = session ?? ChatbotSession();
    final text = _clean(message);
    if (text.trim().isEmpty) return kBotFallback;

    if (text.contains('dari awal') ||
        text.contains('mulai ulang') ||
        _hasAny(text, const ['reset'])) {
      s.reset();
      return 'Oke, kita mulai dari awal. Tulis jumlah orang dan budget, '
          'misalnya "5 orang budget 1 juta".';
    }

    final people = _parsePeople(text);
    final budget = _parseBudget(text);
    final nights = _parseNights(text);
    final categories = _parseCategories(text);

    final wantsRecommendation = people != null ||
        budget != null ||
        (s.pending && (categories.isNotEmpty || nights != null)) ||
        _wantsCategoryTrip(text, categories) ||
        _hasAny(text, const ['rekomendasi', 'rekomen', 'saran', 'cocok']);
    if (wantsRecommendation) {
      return _mergeAndRecommend(
        s,
        people: people,
        budget: budget,
        nights: nights,
        categories: categories,
        destinations: destinations,
        camps: camps,
        tents: tents,
      );
    }

    s.pending = false;
    if (_hasAny(text, _greetings)) return _greetingAnswer;
    return kBotFallback;
  }

  /// `true` jika pengguna menyebut kategori sebagai tujuan: "saya mau pergi ke
  /// danau", "cari gunung", atau hanya "danau".
  static bool _wantsCategoryTrip(String text, Set<String> categories) {
    if (categories.isEmpty) return false;
    if (_tokens(text).length <= 2) return true; // hanya menyebut kategorinya
    return _hasAny(text, const [
      'mau',
      'pergi',
      'ingin',
      'pengen',
      'pingin',
      'cari',
      'carikan',
      'liburan',
      'camping',
      'kemah',
      'berkemah',
      'wisata',
      'jalan',
      'kunjung',
      'menginap',
      'nginap',
      'rencana',
      'tujuan',
      'trip',
    ]);
  }

  /// Menggabungkan angka dari pesan ini dengan ingatan percakapan, lalu
  /// menyusun rekomendasi. Dipakai oleh jalur aturan dan jalur AI.
  static String _mergeAndRecommend(
    ChatbotSession s, {
    required int? people,
    required int? budget,
    required int? nights,
    required Set<String> categories,
    required List<Destination> destinations,
    required List<Camp> camps,
    required List<TentType> tents,
  }) {
    if (people != null && budget != null) {
      // Permintaan baru yang lengkap: mulai dari kalimat ini saja.
      s.people = people;
      s.budget = budget;
      s.nights = nights;
      s.categories = categories;
    } else {
      // Lanjutan percakapan: gabungkan dengan yang sudah disebut.
      s.people = people ?? s.people;
      s.budget = budget ?? s.budget;
      s.nights = nights ?? s.nights;
      if (categories.isNotEmpty) s.categories = categories;
    }
    final answer = _recommend(
      people: s.people,
      budget: s.budget,
      nights: s.nights,
      categories: s.categories,
      destinations: destinations,
      camps: camps,
      tents: tents,
    );
    s.pending = s.people == null || s.budget == null;
    return answer;
  }

  // ── PENGAMBILAN ANGKA DARI KALIMAT ─────────

  /// Huruf kecil, dan titik/koma pemisah ribuan dibuang ("1.000.000" jadi
  /// "1000000").
  static String _clean(String s) => s
      .toLowerCase()
      .replaceAllMapped(RegExp(r'(?<=\d)[.,](?=\d{3}(?!\d))'), (_) => '');

  static int? _parsePeople(String t) {
    final m = RegExp(r'(\d+)\s*(?:orang|org|pax|peserta|personil|jiwa)')
        .firstMatch(t);
    if (m != null) return int.tryParse(m.group(1)!);

    final friends =
        RegExp(r'(\d+)\s*(?:teman|kawan|sahabat)').firstMatch(t);
    if (friends != null) {
      final n = int.tryParse(friends.group(1)!);
      if (n != null) return n + 1; // ditambah dirinya sendiri
    }

    const words = {
      'sendiri': 1,
      'solo': 1,
      'berdua': 2,
      'bertiga': 3,
      'berempat': 4,
      'berlima': 5,
      'berenam': 6,
      'bertujuh': 7,
      'berdelapan': 8,
    };
    final tokens = _tokens(t);
    for (final e in words.entries) {
      if (tokens.contains(e.key)) return e.value;
    }
    return null;
  }

  static int? _parseBudget(String t) {
    final juta = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:juta|jt)').firstMatch(t);
    if (juta != null) {
      final v = double.tryParse(juta.group(1)!.replaceAll(',', '.'));
      if (v != null) return (v * 1000000).round();
    }
    final ribu = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:ribu|rb|k)\b').firstMatch(t);
    if (ribu != null) {
      final v = double.tryParse(ribu.group(1)!.replaceAll(',', '.'));
      if (v != null) return (v * 1000).round();
    }
    for (final m in RegExp(r'\d+').allMatches(t)) {
      final v = int.tryParse(m.group(0)!);
      if (v != null && v >= 10000) return v;
    }
    return null;
  }

  static int? _parseNights(String t) {
    final m = RegExp(r'(\d+)\s*malam').firstMatch(t);
    if (m == null) return null;
    final n = int.tryParse(m.group(1)!);
    return (n != null && n > 0) ? n : null;
  }

  /// Kategori destinasi yang disebut di kalimat. Kosong = semua kategori.
  static Set<String> _parseCategories(String t) {
    final tokens = _tokens(t);
    bool has(String prefix) => tokens.any((w) => w.startsWith(prefix));
    return {
      if (has('gunung')) 'Gunung',
      if (has('danau')) 'Danau',
      if (has('sungai')) 'Sungai',
      if (has('hutan')) 'Hutan',
      if (t.contains('air terjun') || has('terjun')) 'Air Terjun',
    };
  }

  // ── REKOMENDASI TENDA ──────────────────────

  static String _recommend({
    required int? people,
    required int? budget,
    required int? nights,
    required Set<String> categories,
    required List<Destination> destinations,
    required List<Camp> camps,
    required List<TentType> tents,
  }) {
    final label = categories.join(' / ');
    if (categories.isNotEmpty &&
        !destinations.any((d) => categories.contains(d.category))) {
      return 'Maaf, belum ada destinasi kategori **$label**.';
    }
    if (people == null && budget == null) {
      if (categories.isNotEmpty) {
        return _categoryOverview(categories, destinations, camps, tents);
      }
      return 'Boleh saya tahu **berapa orang** yang ikut dan berapa '
          '**budgetnya**? Contoh: "5 orang budget 1 juta".';
    }
    if (people == null) {
      return 'Budget **${Booking.formatRupiah(budget!)}**'
          '${categories.isEmpty ? '' : ' untuk kategori **$label**'} '
          'saya catat. Berapa **orang** yang ikut? Supaya saya bisa pilihkan '
          'tenda yang muat.';
    }
    if (people < 1) {
      return 'Jumlah orangnya belum benar. Coba tulis seperti "4 orang".';
    }

    final all = _options(people, categories, destinations, camps, tents);
    final fitting = all.where((o) => _affordable(o, budget, nights)).toList();

    final header = StringBuffer('Untuk **$people orang**');
    if (categories.isNotEmpty) header.write(' di kategori **$label**');
    if (budget != null) {
      header.write(' dengan budget **${Booking.formatRupiah(budget)}**');
    }
    if (nights != null) header.write(' selama **$nights malam**');
    header.write(':');

    if (all.isEmpty) {
      return '$header\n\nMaaf, belum ada tenda yang muat untuk $people orang '
          '${categories.isEmpty ? '' : 'di kategori $label '}'
          'di satu camp. Coba bagi rombongan jadi beberapa booking, atau '
          'hubungi admin.';
    }

    if (fitting.isEmpty) {
      final cheapest = _cheapestPerDestination(all).first;
      final min = cheapest.perNight * (nights ?? 1);
      return '$header\n\nMaaf, belum ada pilihan yang masuk budget itu. '
          'Pilihan termurah untuk $people orang:\n'
          '${_line(1, cheapest, budget: null, nights: nights)}\n\n'
          'Kamu butuh minimal **${Booking.formatRupiah(min)}** '
          '${nights == null ? 'untuk 1 malam' : 'untuk $nights malam'}.';
    }

    final singles =
        _cheapestPerDestination(fitting.where((o) => o.tents.length == 1))
            .take(3)
            .toList();
    final pairs =
        _cheapestPerDestination(fitting.where((o) => o.tents.length == 2))
            .take(2)
            .toList();

    final out = StringBuffer('$header\n');
    if (singles.isNotEmpty) {
      out.write('\n**Satu tenda muat semua:**\n');
      for (var i = 0; i < singles.length; i++) {
        out.write('${_line(i + 1, singles[i], budget: budget, nights: nights)}\n');
      }
    }
    if (pairs.isNotEmpty) {
      out.write('\n**Dua tenda (biasanya lebih hemat):**\n');
      for (var i = 0; i < pairs.length; i++) {
        out.write('${_line(i + 1, pairs[i], budget: budget, nights: nights)}\n');
      }
      out.write('\nPilihan dua tenda perlu **dua kali booking**.\n');
    }
    if (budget != null && nights == null) {
      out.write('\nBudget dianggap total untuk seluruh rombongan.');
    }
    if (budget == null) {
      out.write('\nSebutkan budget-mu, misalnya "budget 1 juta", supaya saya '
          'saring sesuai anggaran.');
    }
    out.write('\nBuka destinasinya di Beranda lalu pilih **Lihat camp** '
        'untuk memesan.');
    return out.toString().trim();
  }

  /// Semua susunan tenda (satu tenda, atau dua tenda di camp yang sama)
  /// yang muat untuk [people] orang dan stoknya masih ada.
  static List<_Option> _options(
    int people,
    Set<String> categories,
    List<Destination> destinations,
    List<Camp> camps,
    List<TentType> tents,
  ) {
    final options = <_Option>[];
    for (final camp in camps) {
      Destination? dest;
      for (final d in destinations) {
        if (d.slug == camp.destinationSlug) {
          dest = d;
          break;
        }
      }
      if (dest == null) continue;
      if (categories.isNotEmpty && !categories.contains(dest.category)) {
        continue;
      }

      final list = tents
          .where((t) => t.campId == camp.id && t.stock > 0)
          .toList();
      for (var i = 0; i < list.length; i++) {
        final a = list[i];
        if (a.capacity >= people) {
          options.add(_Option(dest.name, camp.name, [a]));
          continue;
        }
        for (var j = i; j < list.length; j++) {
          final b = list[j];
          if (b.capacity >= people) continue; // sudah dihitung sebagai satuan
          if (i == j && a.stock < 2) continue; // butuh dua tenda sejenis
          if (a.capacity + b.capacity >= people) {
            options.add(_Option(dest.name, camp.name, [a, b]));
          }
        }
      }
    }
    return options;
  }

  /// Daftar destinasi dalam kategori yang diminta beserta harga tenda
  /// termurah, lalu meminta jumlah orang dan budget.
  static String _categoryOverview(
    Set<String> categories,
    List<Destination> destinations,
    List<Camp> camps,
    List<TentType> tents,
  ) {
    final lines = <String>[];
    for (final d in destinations) {
      if (!categories.contains(d.category)) continue;
      final campIds =
          camps.where((c) => c.destinationSlug == d.slug).map((c) => c.id);
      final prices = tents
          .where((t) => campIds.contains(t.campId) && t.stock > 0)
          .map((t) => t.price)
          .toList()
        ..sort();
      if (prices.isEmpty) continue;
      lines.add(
        '${lines.length + 1}. **${d.name}** · tenda mulai '
        '${Booking.formatRupiah(prices.first)}/malam',
      );
      if (lines.length == 6) break;
    }
    final label = categories.join(' / ');
    if (lines.isEmpty) {
      return 'Maaf, belum ada tenda yang tersedia di kategori **$label**.';
    }
    return 'Destinasi **$label** yang tersedia:\n${lines.join('\n')}\n\n'
        'Boleh saya tahu **berapa orang** yang ikut dan berapa **budgetnya**? '
        'Contoh: "5 orang budget 1 juta", supaya saya pilihkan tenda yang '
        'cocok.';
  }

  static bool _affordable(_Option o, int? budget, int? nights) {
    if (budget == null) return true;
    return o.perNight * (nights ?? 1) <= budget;
  }

  /// Termurah per destinasi, urut dari yang paling murah.
  static List<_Option> _cheapestPerDestination(Iterable<_Option> options) {
    final sorted = options.toList()
      ..sort((a, b) => a.perNight.compareTo(b.perNight));
    final seen = <String>{};
    return [
      for (final o in sorted)
        if (seen.add(o.destinationName)) o,
    ];
  }

  static String _line(int no, _Option o,
      {required int? budget, required int? nights}) {
    final tentNames = o.tents.map((t) => t.name).join(' + ');
    final price = '${Booking.formatRupiah(o.perNight)}/malam';
    final b = StringBuffer(
      '$no. **${o.destinationName}** · ${o.campName} · $tentNames · $price',
    );
    if (nights != null) {
      b.write(' → total ${Booking.formatRupiah(o.perNight * nights)}');
    } else if (budget != null) {
      final fit = budget ~/ o.perNight;
      b.write(
        ' → muat **$fit malam** (${Booking.formatRupiah(o.perNight * fit)})',
      );
    }
    return b.toString();
  }

  // ── PEMBANTU PENCOCOKAN KATA ───────────────

  static Set<String> _tokens(String text) =>
      RegExp(r'[a-z0-9]+').allMatches(text).map((m) => m.group(0)!).toSet();

  static bool _hasAny(String text, List<String> words) {
    final tokens = _tokens(text);
    return words.any((w) => _matches(text, tokens, w));
  }

  /// Kata pendek (3 huruf atau kurang) harus sama persis supaya "hi" tidak
  /// cocok dengan "hindari". Kata lebih panjang boleh berimbuhan
  /// ("bayar" cocok dengan "bayarnya").
  static bool _matches(String text, Set<String> tokens, String kw) {
    if (kw.contains(' ')) return text.contains(kw);
    if (kw.length <= 3) return tokens.contains(kw);
    return tokens.any((t) => t.startsWith(kw));
  }
}

/// Ingatan percakapan: jumlah orang, budget, malam, dan kategori yang sudah
/// disebut, supaya pesan lanjutan seperti "1 orang saja" tetap nyambung.
class ChatbotSession {
  int? people;
  int? budget;
  int? nights;
  Set<String> categories = {};

  /// `true` jika balasan terakhir masih menunggu jumlah orang atau budget.
  bool pending = false;

  void reset() {
    people = null;
    budget = null;
    nights = null;
    categories = {};
    pending = false;
  }
}

const String kBotFallback =
    'Maaf, saya belum paham. Saya bisa mencarikan tenda yang cocok untukmu. '
    'Tulis jumlah orang, budget, dan tujuan, misalnya "5 orang budget 1 juta" '
    'atau "mau ke danau".';

/// Satu susunan tenda yang ditawarkan (1 atau 2 tenda di satu camp).
class _Option {
  _Option(this.destinationName, this.campName, this.tents);

  final String destinationName;
  final String campName;
  final List<TentType> tents;

  int get perNight => tents.fold(0, (sum, t) => sum + t.price);
}

const List<String> _greetings = [
  'halo',
  'hai',
  'hi',
  'hello',
  'selamat',
  'assalamualaikum',
];

const String _greetingAnswer =
    'Halo! Saya asisten CampKu. Saya bisa mencarikan tenda yang cocok. '
    'Tulis jumlah orang, budget, dan tujuan, misalnya "5 orang budget 1 juta" '
    'atau "mau ke danau".';

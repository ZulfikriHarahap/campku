import 'package:campku/data/booking_data.dart';
import 'package:campku/data/camp_data.dart';
import 'package:campku/data/destinations_data.dart';
import 'package:campku/data/tent_data.dart';
import 'package:campku/services/camp_service.dart';
import 'package:campku/services/destination_service.dart';
import 'package:campku/services/tent_service.dart';

/// Chatbot CampKu berbasis aturan (tanpa AI).
///
/// Ada dua kemampuan:
/// 1. Menjawab pertanyaan umum lewat pencocokan kata kunci.
/// 2. Memberi rekomendasi tenda dari kalimat yang berisi jumlah orang,
///    budget, dan (opsional) jumlah malam. Angka diambil dari kalimat, lalu
///    dihitung terhadap data destinasi, camp, dan tenda yang ada.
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
        _hasAny(text, const ['rekomendasi', 'rekomen', 'saran', 'cocok']);
    if (wantsRecommendation) {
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

    s.pending = false;
    final topic = _bestTopic(text);
    if (topic == null) return kBotFallback;
    if (topic == _Topic.harga) return _priceAnswer(tents);
    return _answers[topic]!;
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

  // ── JAWABAN UMUM (KATA KUNCI) ──────────────

  static _Topic? _bestTopic(String text) {
    final tokens = _tokens(text);
    _Topic? best;
    var bestScore = 0;
    for (final e in _keywords.entries) {
      var score = 0;
      for (final kw in e.value) {
        if (_matches(text, tokens, kw)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        best = e.key;
      }
    }
    return best;
  }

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

  static String _priceAnswer(List<TentType> tents) {
    final prices = tents.where((t) => t.stock > 0).map((t) => t.price).toList()
      ..sort();
    final base = 'Harga tenda dihitung **per malam** dan berbeda tiap tipe. '
        'Total harga otomatis dihitung dari jumlah malam yang kamu pilih.';
    if (prices.isEmpty) return base;
    return '$base\n\nSaat ini harganya mulai dari '
        '**${Booking.formatRupiah(prices.first)}** sampai '
        '**${Booking.formatRupiah(prices.last)}** per malam. '
        'Lihat harga tiap tipe di halaman camp.';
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
    'Maaf, saya belum paham pertanyaan itu. Saya bisa bantu soal **booking, '
    'pembayaran, tiket, favorit, harga, dan stok tenda**. Kamu juga bisa '
    'tulis jumlah orang dan budget, misalnya "5 orang budget 1 juta", '
    'untuk saya carikan tenda yang cocok.';

/// Satu susunan tenda yang ditawarkan (1 atau 2 tenda di satu camp).
class _Option {
  _Option(this.destinationName, this.campName, this.tents);

  final String destinationName;
  final String campName;
  final List<TentType> tents;

  int get perNight => tents.fold(0, (sum, t) => sum + t.price);
}

enum _Topic {
  sapaan,
  caraBooking,
  pembayaran,
  status,
  ditolak,
  stok,
  harga,
  favorit,
  selesai,
  kategori,
  akun,
}

const Map<_Topic, List<String>> _keywords = {
  _Topic.sapaan: ['halo', 'hai', 'hi', 'selamat', 'hello', 'assalamualaikum'],
  _Topic.caraBooking: ['pesan', 'booking', 'order', 'cara', 'memesan'],
  _Topic.pembayaran: ['bayar', 'transfer', 'bukti', 'pembayaran'],
  _Topic.status: [
    'status',
    'disetujui',
    'setujui',
    'menunggu',
    'belum',
    'tiket',
  ],
  _Topic.ditolak: ['tolak', 'ditolak', 'gagal'],
  _Topic.stok: ['penuh', 'stok', 'habis', 'tersedia', 'kosong'],
  _Topic.harga: ['harga', 'biaya', 'tarif', 'berapa', 'mahal', 'murah'],
  _Topic.favorit: ['favorit', 'suka', 'simpan', 'hati'],
  _Topic.selesai: ['selesai', 'checkout', 'menyelesaikan'],
  _Topic.kategori: [
    'destinasi',
    'kategori',
    'gunung',
    'danau',
    'sungai',
    'hutan',
    'terjun',
    'wisata',
  ],
  _Topic.akun: ['sandi', 'password', 'profil', 'akun', 'nama'],
};

const Map<_Topic, String> _answers = {
  _Topic.sapaan:
      'Halo! Saya asisten CampKu. Saya bisa bantu soal cara booking, '
          'pembayaran, tiket, favorit, dan ketersediaan tenda. Kamu juga bisa '
          'tulis jumlah orang dan budget, misalnya "5 orang budget 1 juta", '
          'untuk saya carikan tenda yang cocok.',
  _Topic.caraBooking: 'Caranya:\n'
      '1. Pilih destinasi di Beranda, lalu ketuk **Lihat camp**.\n'
      '2. Pilih tipe tenda, lalu tekan **Booking Tenda**.\n'
      '3. Tentukan tanggal check-in dan jumlah malam.\n'
      '4. Tekan **Lanjut ke Pembayaran**, unggah foto bukti transfer, lalu '
      '**Kirim & Bayar**.',
  _Topic.pembayaran:
      'Transfer sesuai total harga, lalu unggah foto bukti transfer di '
          'halaman Pembayaran. Ukuran foto maksimal 600 KB. Admin akan '
          'memeriksa buktinya sebelum booking disetujui.',
  _Topic.status: 'Setelah kamu membayar, status booking adalah **Menunggu '
      'persetujuan** sampai admin memeriksa bukti pembayaranmu. Pantau di tab '
      '**Tiket**. Statusnya akan berubah menjadi **Disetujui** atau '
      '**Ditolak**.',
  _Topic.ditolak:
      'Booking ditolak biasanya karena bukti pembayaran belum sesuai. Stok '
          'tanggalnya otomatis dibuka kembali, jadi kamu bisa memesan ulang '
          'dengan bukti yang benar.',
  _Topic.stok:
      'Stok dihitung **per tanggal**. Kalau tenda penuh di satu tanggal, '
          'coba pilih tanggal lain atau tipe tenda lain. Tenda yang sama '
          'tetap bisa dipesan di tanggal yang masih kosong.',
  _Topic.harga: '', // dijawab oleh _priceAnswer
  _Topic.favorit:
      'Ketuk ikon **hati** pada kartu destinasi. Semua favoritmu terkumpul '
          'di tab **Favorit**. Ketuk hati sekali lagi untuk menghapusnya.',
  _Topic.selesai:
      'Buka tiket di tab **Tiket**, lalu tekan **Selesai** setelah menginap. '
          'Booking akan dihapus dari riwayat dan stok tanggalnya kembali '
          'seperti semula.',
  _Topic.kategori:
      'Ada lima kategori: **Gunung, Danau, Sungai, Hutan, dan Air Terjun**. '
          'Buka salah satunya di Beranda, atau cari dengan kata kunci di '
          'kolom pencarian.',
  _Topic.akun:
      'Buka tab **Profil**. Di sana kamu bisa memilih **Edit profil** untuk '
          'mengubah nama dan foto, atau **Ubah kata sandi** (minimal 6 '
          'karakter).',
};

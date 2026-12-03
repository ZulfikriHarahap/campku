import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:campku/shared/data/booking_data.dart';
import 'package:campku/shared/data/camp_data.dart';
import 'package:campku/shared/data/destinations_data.dart';
import 'package:campku/shared/data/tent_data.dart';
import 'package:campku/shared/services/auth_service.dart';

/// Data booking disimpan di Firestore koleksi `bookings`; bukti pembayaran
/// (foto) disimpan terpisah di `payment_proofs/{idBooking}` supaya hanya
/// pemilik dan admin yang bisa membacanya.
class BookingService extends ChangeNotifier {
  BookingService._();

  static final BookingService instance = BookingService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  final List<Booking> _items = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// Mulai mendengarkan Firestore (koleksi `bookings`). Dipanggil setelah
  /// login. Tidak dipanggil di tes, jadi tes tetap memakai data lokal.
  void start() {
    if (_sub != null) return;
    _sub = _db.collection('bookings').orderBy('createdAt').snapshots().listen(
      (snap) {
        _items
          ..clear()
          ..addAll(snap.docs.map((d) => Booking.fromMap(d.id, d.data())));
        notifyListeners();
      },
      onError: (Object e) => debugPrint('BookingService: $e'),
    );
  }

  /// Berhenti mendengarkan Firestore dan mengosongkan cache (saat keluar).
  void stop() {
    _sub?.cancel();
    _sub = null;
    _items.clear();
    notifyListeners();
  }

  /// Menjalankan penulisan Firestore tanpa menunggu hasilnya; hanya aktif
  /// bila listener berjalan (bukan di tes). Jika gagal, listener
  /// mengembalikan data ke kondisi di server.
  void _sync(Future<void> Function() op) {
    if (_sub == null) return;
    op().catchError((Object e) => debugPrint('BookingService: $e'));
  }

  // ── READ ──────────────────────────────────

  List<Booking> get all =>
      List<Booking>.unmodifiable(_items.reversed.toList());

  /// Booking milik satu akun, terbaru lebih dulu (FR-07: tiket/riwayat).
  List<Booking> byUser(String email) =>
      _items.where((b) => b.userEmail == email).toList().reversed.toList();

  List<Booking> get pending =>
      _items.where((b) => b.approval == BookingApproval.menunggu).toList();

  Booking? findById(String id) {
    for (final b in _items) {
      if (b.id == id) return b;
    }
    return null;
  }

  String _uniqueId() {
    var id = 'BK${DateTime.now().millisecondsSinceEpoch}';
    while (findById(id) != null) {
      id = 'BK${DateTime.now().millisecondsSinceEpoch}';
    }
    return id;
  }

  // ── STOK PER TANGGAL ──────────────────────────

  bool _isBooked(Booking b) => b.approval != BookingApproval.ditolak;

  bool _overlaps(Booking b, DateTime checkIn, DateTime checkOut) =>
      b.checkIn.isBefore(checkOut) && checkIn.isBefore(b.checkOut);

  /// Jumlah unit tipe tenda [tentTypeId] yang sudah terpakai booking aktif
  /// (bukan yang ditolak) pada rentang tanggal [checkIn]..[checkIn]+[nights].
  int bookedUnits({
    required String tentTypeId,
    required DateTime checkIn,
    required int nights,
  }) {
    final checkOut = checkIn.add(Duration(days: nights));
    return _items
        .where((b) =>
            b.tentTypeId == tentTypeId &&
            _isBooked(b) &&
            _overlaps(b, checkIn, checkOut))
        .length;
  }

  /// Sisa stok [tent] yang masih bisa dibooking untuk [checkIn] sebanyak
  /// [nights] malam. Bisa dipakai untuk menampilkan sisa stok per tanggal
  /// sebelum user melanjutkan ke pembayaran.
  int availableStock(TentType tent, DateTime checkIn, int nights) {
    final terpakai = bookedUnits(
      tentTypeId: tent.id,
      checkIn: checkIn,
      nights: nights,
    );
    final sisa = tent.stock - terpakai;
    return sisa < 0 ? 0 : sisa;
  }

  // ── BUAT BOOKING (user) ──────────────────────

  /// Membuat booking baru untuk akun yang sedang masuk. Melempar
  /// [StateError] jika belum masuk atau stok tipe tenda ini sudah habis
  /// untuk tanggal yang dipilih.
  Booking create({
    required String destinationName,
    required Camp camp,
    required TentType tent,
    required DateTime checkIn,
    required int nights,
    bool hasProof = false,
  }) {
    final user = AuthService.currentUser;
    if (user == null) {
      throw StateError('Harus masuk untuk melakukan booking.');
    }
    if (nights < 1) {
      throw ArgumentError('Jumlah malam minimal 1.');
    }
    if (availableStock(tent, checkIn, nights) <= 0) {
      throw StateError(
        'Stok tipe tenda ini sudah habis untuk tanggal yang dipilih.',
      );
    }

    final booking = Booking(
      id: _uniqueId(),
      userEmail: user.email,
      destinationName: destinationName,
      campId: camp.id,
      campName: camp.name,
      tentTypeId: tent.id,
      tentName: tent.name,
      pricePerNight: tent.price,
      checkIn: checkIn,
      nights: nights,
      totalPrice: tent.price * nights,
      createdAt: DateTime.now(),
      hasProof: hasProof,
    );
    _items.add(booking);
    notifyListeners();
    return booking;
  }

  /// Membuat booking beserta bukti pembayarannya lalu menyimpan keduanya ke
  /// Firestore. Melempar [StateError] jika gagal (cache lokal dikembalikan).
  Future<Booking> createWithProof({
    required String destinationName,
    required Camp camp,
    required TentType tent,
    required DateTime checkIn,
    required int nights,
    required Uint8List proof,
  }) async {
    if (proof.isEmpty) {
      throw StateError('Bukti pembayaran wajib diunggah.');
    }
    if (proof.length > kMaxPhotoBytes) {
      throw StateError('Ukuran bukti pembayaran terlalu besar (maks. 600 KB).');
    }
    final booking = create(
      destinationName: destinationName,
      camp: camp,
      tent: tent,
      checkIn: checkIn,
      nights: nights,
      hasProof: true,
    );
    try {
      final batch = _db.batch();
      batch.set(_db.collection('bookings').doc(booking.id), booking.toMap());
      batch.set(_db.collection('payment_proofs').doc(booking.id), {
        'bookingId': booking.id,
        'userEmail': booking.userEmail,
        'image': base64Encode(proof),
        'createdAt': booking.createdAt.millisecondsSinceEpoch,
      });
      await batch.commit().timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('BookingService.createWithProof: $e');
      _items.removeWhere((b) => b.id == booking.id);
      notifyListeners();
      throw StateError('Gagal menyimpan booking. Periksa koneksi lalu coba lagi.');
    }
    return booking;
  }

  /// Mengambil foto bukti pembayaran dari Firestore (pemilik booking atau
  /// admin). Mengembalikan `null` jika tidak ada.
  Future<Uint8List?> loadProof(String bookingId) async {
    final snap = await _db.collection('payment_proofs').doc(bookingId).get();
    final raw = snap.data()?['image'];
    if (raw is! String || raw.isEmpty) return null;
    return base64Decode(raw);
  }

  // ── PERSETUJUAN (admin) ──────────────────────

  void approve(String id) {
    _requireAdmin();
    _setApproval(id, BookingApproval.disetujui);
  }

  /// Menolak booking. Karena stok dihitung dinamis per tanggal lewat
  /// [availableStock] (yang mengecualikan booking berstatus ditolak),
  /// menolak booking otomatis membebaskan kembali slot tanggalnya untuk
  /// dibooking user lain.
  void reject(String id) {
    _requireAdmin();
    if (findById(id) == null) {
      throw ArgumentError('Booking "$id" tidak ditemukan.');
    }
    _setApproval(id, BookingApproval.ditolak);
  }

  /// Menghapus booking dari riwayat secara permanen (berbeda dari
  /// [reject], yang hanya mengubah status). Karena stok dihitung dinamis
  /// dari daftar booking aktif lewat [availableStock], menghapus booking
  /// otomatis mengembalikan stok tanggalnya seperti semula.
  /// Mengembalikan `false` jika id tidak ditemukan.
  bool delete(String id) {
    _requireAdmin();
    final before = _items.length;
    _items.removeWhere((b) => b.id == id);
    if (_items.length == before) return false;
    notifyListeners();
    _sync(() async {
      final batch = _db.batch();
      batch.delete(_db.collection('bookings').doc(id));
      batch.delete(_db.collection('payment_proofs').doc(id));
      await batch.commit();
    });
    return true;
  }

  void _setApproval(String id, BookingApproval approval) {
    final i = _items.indexWhere((b) => b.id == id);
    if (i == -1) throw ArgumentError('Booking "$id" tidak ditemukan.');
    _items[i] = _items[i].copyWith(approval: approval);
    notifyListeners();
    _sync(() => _db
        .collection('bookings')
        .doc(id)
        .update({'approval': approval.name}));
  }

  /// Mengembalikan data ke kondisi kosong. Untuk pengujian.
  @visibleForTesting
  void reset() {
    _items.clear();
    notifyListeners();
  }

  static void _requireAdmin() {
    if (!(AuthService.currentUser?.isAdmin ?? false)) {
      throw StateError('Hanya admin yang boleh menyetujui/menolak booking.');
    }
  }
}

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:campku/shared/data/tent_data.dart';
import 'package:campku/shared/services/auth_service.dart';

class TentService extends ChangeNotifier {
  TentService._();

  static final TentService instance = TentService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  final List<TentType> _items = List<TentType>.of(kTentTypes);

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// Mulai mendengarkan Firestore (koleksi `tent_types`). Dipanggil sekali dari
  /// `main()` setelah Firebase diinisialisasi. Tidak dipanggil di tes, jadi
  /// tes tetap memakai data contoh lokal.
  void start() {
    if (_sub != null) return;
    _sub = FirebaseFirestore.instance
        .collection('tent_types')
        .orderBy('order')
        .snapshots()
        .listen(
      (snap) {
        _items
          ..clear()
          ..addAll(snap.docs.map((d) => TentType.fromMap(d.id, d.data())));
        notifyListeners();
      },
      onError: (Object e) => debugPrint('TentService: $e'),
    );
  }

  /// Berhenti mendengarkan Firestore (dipanggil saat keluar dari akun).
  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  // ── READ ──────────────────────────────────

  List<TentType> get all => List<TentType>.unmodifiable(_items);

  List<TentType> byCamp(String campId) =>
      _items.where((t) => t.campId == campId).toList();

  TentType? findById(String id) {
    for (final t in _items) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool nameTaken(String name, {required String campId, String? exceptId}) {
    final target = _normalize(name);
    return _items.any(
      (t) =>
          t.id != exceptId &&
          t.campId == campId &&
          _normalize(t.name) == target,
    );
  }

  static String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _slugify(String name) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return slug.isEmpty ? 'tenda' : slug;
  }

  /// Id unik berbasis nama, contoh: "Tenda Dome" -> "tt_tenda_dome".
  String uniqueId(String name) {
    final base = 'tt_${_slugify(name)}';
    var id = base;
    var n = 2;
    while (findById(id) != null) {
      id = '${base}_$n';
      n++;
    }
    return id;
  }

  // ── CREATE / UPDATE / DELETE (khusus admin) ─

  /// Menyimpan tipe tenda baru ke Firestore lalu memperbarui cache lokal.
  Future<TentType> create(TentType t) async {
    _requireAdmin();
    if (findById(t.id) != null) {
      throw ArgumentError('Id "${t.id}" sudah dipakai.');
    }
    await _db.collection('tent_types').doc(t.id).set({
      ...t.toMap(),
      'order': _items.length,
    });
    // Listener Firestore (snapshots) sering sudah memasukkan dokumen ini ke
    // cache lokal begitu `set()` dipanggil. Tambahkan hanya jika belum ada,
    // supaya data tidak tampil dobel.
    return findById(t.id) ?? _insert(t);
  }

  /// Menyimpan perubahan tipe tenda ke Firestore lalu memperbarui cache lokal.
  Future<void> edit(TentType t) async {
    _requireAdmin();
    _requireIndex(t.id);
    await _db.collection('tent_types').doc(t.id).set(
          t.toMap(),
          SetOptions(merge: true),
        );
    final i = _items.indexWhere((e) => e.id == t.id);
    if (i != -1) _replace(i, t);
  }

  /// Menghapus tipe tenda dari Firestore.
  /// Mengembalikan `false` jika id tidak ditemukan.
  Future<bool> remove(String id) async {
    _requireAdmin();
    _requireIndex(id);
    await _db.collection('tent_types').doc(id).delete();
    return delete(id);
  }

  TentType add(TentType t) {
    _requireAdmin();
    if (findById(t.id) != null) {
      throw ArgumentError('Id "${t.id}" sudah dipakai.');
    }
    return _insert(t);
  }

  void update(TentType t) {
    _requireAdmin();
    _replace(_requireIndex(t.id), t);
  }

  /// Mengembalikan `false` jika id tidak ditemukan.
  bool delete(String id) {
    _requireAdmin();
    final i = _items.indexWhere((t) => t.id == id);
    if (i == -1) return false;
    _items.removeAt(i);
    notifyListeners();
    return true;
  }

  /// Menyesuaikan stok tipe tenda (delta bisa positif atau negatif),
  /// stok tidak boleh turun di bawah 0. Khusus admin.
  void adjustStock(String id, int delta) {
    _requireAdmin();
    final t = findById(id);
    if (t == null) {
      throw ArgumentError('Tipe tenda "$id" tidak ditemukan.');
    }
    final newStock = t.stock + delta;
    update(t.copyWith(stock: newStock < 0 ? 0 : newStock));
  }

  /// Dipanggil oleh [CampService] saat camp dihapus, supaya tipe tenda
  /// yatim piatu ikut terhapus. Tidak memerlukan login admin karena hanya
  /// dipanggil dari alur hapus camp yang sudah divalidasi di sana.
  void deleteByCamp(String campId) {
    final before = _items.length;
    _items.removeWhere((t) => t.campId == campId);
    if (_items.length != before) notifyListeners();
  }

  /// Mengembalikan data ke kondisi awal ([kTentTypes]). Untuk pengujian.
  @visibleForTesting
  void reset() {
    _items.clear();
    _items.addAll(kTentTypes);
    notifyListeners();
  }

  int _requireIndex(String id) {
    final i = _items.indexWhere((e) => e.id == id);
    if (i == -1) throw ArgumentError('Tipe tenda "$id" tidak ditemukan.');
    return i;
  }

  TentType _insert(TentType t) {
    _items.add(t);
    notifyListeners();
    return t;
  }

  void _replace(int i, TentType t) {
    _items[i] = t;
    notifyListeners();
  }

  static void _requireAdmin() {
    if (!(AuthService.currentUser?.isAdmin ?? false)) {
      throw StateError('Hanya admin yang boleh mengubah data tipe tenda.');
    }
  }
}

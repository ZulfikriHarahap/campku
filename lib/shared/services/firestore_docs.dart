import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Membaca dokumen koleksi menjadi objek, urut menurut field `order`.
///
/// Dokumen tanpa `order` tetap ikut (di urutan akhir), dan dokumen yang
/// isinya rusak dilewati supaya tidak menggagalkan seluruh daftar.
List<T> parseDocs<T>(
  QuerySnapshot<Map<String, dynamic>> snap,
  T Function(String id, Map<String, dynamic> data) fromMap,
  String label,
) {
  int orderOf(Map<String, dynamic> m) {
    final o = m['order'];
    return o is num ? o.toInt() : 1 << 30;
  }

  final docs = snap.docs.toList()
    ..sort((a, b) => orderOf(a.data()).compareTo(orderOf(b.data())));
  final out = <T>[];
  for (final d in docs) {
    try {
      out.add(fromMap(d.id, d.data()));
    } catch (e) {
      debugPrint('$label: dokumen ${d.id} dilewati ($e)');
    }
  }
  return out;
}

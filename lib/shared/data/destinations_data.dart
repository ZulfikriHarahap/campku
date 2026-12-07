import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Kategori wisata (FR-02): daftar tetap yang tidak diubah lewat CRUD admin.
class Category {
  const Category(this.label, this.icon, this.tagline);
  final String label;
  final IconData icon;

  /// Kalimat singkat yang tampil di kartu kategori pada beranda.
  final String tagline;

  /// Foto representatif kategori, dipakai di header & kartu kategori beranda.
  String get imageAsset =>
      'assets/images/category_${label.toLowerCase().replaceAll(' ', '_')}.jpg';
}

const List<Category> kCategories = [
  Category('Gunung', Icons.terrain, 'Pendakian dan camping di ketinggian'),
  Category('Danau', Icons.water, 'Camping tepi danau yang tenang'),
  Category('Air Terjun', Icons.waves, 'Suara air dan udara yang sejuk'),
  Category('Hutan', Icons.forest, 'Trekking dan bertemu satwa liar'),
  Category('Sungai', Icons.rowing, 'Susur sungai dan arung jeram'),
];

/// Data destinasi wisata (FR-03).
const int kMaxPhotoBytes = 600 * 1024;

class Destination {
  const Destination({
    required this.slug,
    required this.name,
    required this.category,
    required this.description,
    this.imageBytes,
  });

  /// Kunci unik, dipakai untuk relasi Camp, nama file foto, dan favorit.
  final String slug;
  final String name;
  final String category;
  final String description;

  /// Foto destinasi yang diunggah admin, disimpan di Firestore sebagai base64 pada field `image`.
  final Uint8List? imageBytes;

  factory Destination.fromMap(String id, Map<String, dynamic> m) => Destination(
        slug: id,
        name: m['name'] as String,
        category: _canonicalCategory(m['category']),
        description: (m['description'] as String?) ?? '',
        imageBytes: _decodeImage(m['image']),
      );

  /// Menyamakan penulisan kategori ("gunung " jadi "Gunung"); selain itu ditolak.
  static String _canonicalCategory(Object? raw) {
    final text = raw is String ? raw.trim().toLowerCase() : '';
    for (final c in kCategories) {
      if (c.label.toLowerCase() == text) return c.label;
    }
    throw FormatException('Kategori tidak dikenal: $raw');
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'description': description,
        if (imageBytes != null) 'image': base64Encode(imageBytes!),
      };

  static Uint8List? _decodeImage(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null; // data foto rusak: tampil sebagai ilustrasi cadangan
    }
  }

  IconData get categoryIcon =>
      kCategories.firstWhere((c) => c.label == category).icon;
}

import 'package:flutter/material.dart';

/// Meminta izin pengguna sebelum aplikasi membuka galeri foto.
Future<bool> askPhotoPermission(
  BuildContext context, {
  String purpose = 'memilih foto',
}) async {
  final allowed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.photo_library_outlined),
      title: const Text('Izinkan akses foto?'),
      content: Text(
        'CampKu membutuhkan akses ke galeri hanya untuk $purpose. '
        'Foto yang tidak kamu pilih tidak akan dibaca.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Tolak'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Izinkan'),
        ),
      ],
    ),
  );
  return allowed ?? false;
}

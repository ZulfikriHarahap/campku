import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:campku/shared/theme/app_theme.dart';

/// Avatar pengguna: foto profil jika ada, jika tidak huruf awal nama.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.initial,
    this.photo,
    this.radius = 20,
    this.backgroundColor = kAccent,
    this.fontSize,
  });

  final String initial;
  final Uint8List? photo;
  final double radius;
  final Color backgroundColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final bytes = photo;
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes == null
          ? Text(
              initial,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: fontSize ?? radius * 0.8,
              ),
            )
          : null,
    );
  }
}

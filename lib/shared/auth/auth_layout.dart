import 'package:flutter/material.dart';
import 'package:campku/shared/widgets/curved_layout.dart';
import 'package:flutter/services.dart';

import 'package:campku/shared/theme/app_theme.dart';

/// Kerangka halaman login & register: header biru melengkung berisi logo,
/// dan judul, lalu kartu putih berisi form.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.child,
    this.showBack = false,
  });

  final String title;
  final Widget child;
  final bool showBack;

  static const double _maxWidth = 460;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kBackground,
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Biru menutup sampai ke tepi atas layar (di bawah status bar).
                CurvedHeader(
                  maxWidth: _maxWidth,
                  padding: EdgeInsets.fromLTRB(
                    showBack ? 12 : 24,
                    top + 12,
                    24,
                    16,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxWidth),
                      child: SizedBox(
                        width: double.infinity,
                        child: _headerContent(context),
                      ),
                    ),
                  ),
                ),
                CurvedBody(
                  maxWidth: _maxWidth,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (showBack)
              IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.maybePop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withAlpha(40),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_back),
              ),
            if (showBack) const SizedBox(width: 8),
            const Icon(Icons.terrain, color: kAccent, size: 26),
            const SizedBox(width: 8),
            const Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                children: [
                  TextSpan(text: 'Camp', style: TextStyle(color: Colors.white)),
                  TextSpan(text: 'Ku', style: TextStyle(color: kAccent)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Padding(
          padding: EdgeInsets.only(left: showBack ? 8 : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Banner pesan error di atas tombol kirim.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDECEA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kError.withAlpha(90)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: kError, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: kError, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// VALIDATOR
// ─────────────────────────────────────────────
String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Masukkan email.';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'Format email belum benar. Contoh: nama@email.com';
  }
  return null;
}

String? validateNewPassword(String? value) {
  if (value == null || value.length < 6) {
    return 'Kata sandi minimal 6 karakter.';
  }
  return null;
}

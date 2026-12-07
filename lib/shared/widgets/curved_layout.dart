import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:campku/shared/theme/app_theme.dart';

const double kCapHeight = 28;

/// Jarak kartu putih ke tepi kiri/kanan layar.
const double kCardGap = 12;

/// Kelengkungan sudut kartu putih.
const double kCardRadius = 22;

/// Seberapa tinggi puncak kubah abu-abu dibanding sudut layar.
const double kDomeDepth = 20;

/// Garis tipis di sekeliling kartu putih.
const Color kCardBorder = Color(0xFFE2E6EA);

const BoxDecoration _fullCardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(kCardRadius)),
  border: Border.fromBorderSide(BorderSide(color: kCardBorder)),
);

const BoxDecoration _sideDecoration = BoxDecoration(
  color: Colors.white,
  border: Border(
    left: BorderSide(color: kCardBorder),
    right: BorderSide(color: kCardBorder),
  ),
);

const LinearGradient _headerGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [kPrimary, kPrimaryLight],
);

/// Mengisi area di bawah lengkung dengan warna latar halaman.
class _DomePainter extends CustomPainter {
  const _DomePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width / 2,
        size.height - 2 * kDomeDepth,
        size.width,
        size.height,
      )
      // Lebihkan 1 piksel ke bawah supaya tidak ada garis biru tipis.
      ..lineTo(size.width, size.height + 1)
      ..lineTo(0, size.height + 1)
      ..close();
    canvas.drawPath(path, Paint()..color = kBackground);
  }

  @override
  bool shouldRepaint(covariant _DomePainter oldDelegate) => false;
}

/// Membatasi lebar kartu (dipakai halaman login agar tetap rapi di layar lebar).
Widget _limitWidth(double? maxWidth, Widget child) {
  if (maxWidth == null) return child;
  return Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Bagian bawah header yang melengkung.
class CurvedCap extends StatelessWidget {
  const CurvedCap({super.key, this.maxWidth});

  /// Lebar maksimum kartu termasuk jarak tepi (null = selebar layar).
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    const fullHeight = kCapHeight + kCardRadius;
    const lipHeight = kCapHeight + 1;
    final lip = SizedBox(
      height: lipHeight,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: fullHeight,
          maxHeight: fullHeight,
          child: Container(
            height: fullHeight,
            decoration: _fullCardDecoration,
          ),
        ),
      ),
    );

    return SizedBox(
      height: kCapHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _DomePainter()),
          ),
          Positioned(
            left: kCardGap,
            right: kCardGap,
            top: 0,
            height: lipHeight,
            child: _limitWidth(
              maxWidth == null ? null : maxWidth! - 2 * kCardGap,
              lip,
            ),
          ),
        ],
      ),
    );
  }
}

/// Penutup kartu putih: sudut bawah yang membulat.
class CurvedEnd extends StatelessWidget {
  const CurvedEnd({super.key, this.bottomMargin = 24, this.maxWidth});

  final double bottomMargin;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    const fullHeight = kCardRadius * 2;
    final lip = SizedBox(
      height: kCardRadius,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.bottomCenter,
          minHeight: fullHeight,
          maxHeight: fullHeight,
          child: Container(
            height: fullHeight,
            decoration: _fullCardDecoration,
          ),
        ),
      ),
    );
    // Digeser 1 piksel ke atas agar menutup celah dengan badan kartu.
    return Transform.translate(
      offset: const Offset(0, -1),
      child: Padding(
        padding: EdgeInsets.fromLTRB(kCardGap, 0, kCardGap, bottomMargin),
        child: _limitWidth(
          maxWidth == null ? null : maxWidth! - 2 * kCardGap,
          lip,
        ),
      ),
    );
  }
}

/// Header biru dengan batas bawah melengkung.
class CurvedHeader extends StatelessWidget {
  const CurvedHeader({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.background,
    this.maxWidth,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Widget? background;

  /// Lebar maksimum kartu di bawah header (null = selebar layar).
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: background ??
              const DecoratedBox(
                decoration: BoxDecoration(gradient: _headerGradient),
              ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: padding, child: child),
            CurvedCap(maxWidth: maxWidth),
          ],
        ),
      ],
    );
  }
}

/// Badan kartu putih untuk konten non-sliver (ListView / Column).
class CurvedBody extends StatelessWidget {
  const CurvedBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 8),
    this.maxWidth,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final card = Padding(
      padding: const EdgeInsets.symmetric(horizontal: kCardGap),
      child: DecoratedBox(
        decoration: _sideDecoration,
        child: Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _limitWidth(maxWidth, card),
        CurvedEnd(maxWidth: maxWidth),
      ],
    );
  }
}

/// Badan kartu putih untuk konten sliver.
class SliverCurvedBody extends StatelessWidget {
  const SliverCurvedBody({super.key, required this.sliver});

  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: kCardGap),
          sliver: DecoratedSliver(
            decoration: _sideDecoration,
            sliver: sliver,
          ),
        ),
        const SliverToBoxAdapter(child: CurvedEnd()),
      ],
    );
  }
}

/// Halaman berisi daftar dengan header melengkung.
class CurvedListView extends StatelessWidget {
  const CurvedListView({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBack = true,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 8),
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.onDrag,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final EdgeInsetsGeometry padding;
  final List<Widget> children;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final canBack = showBack && Navigator.canPop(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomScrollView(
        keyboardDismissBehavior: keyboardDismissBehavior,
        slivers: [
          SliverToBoxAdapter(
            child: CurvedHeader(
              padding: EdgeInsets.fromLTRB(canBack ? 12 : 20, top + 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (canBack)
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.maybePop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withAlpha(40),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.arrow_back),
                    )
                  else
                    const SizedBox(height: 8),
                  const SizedBox(height: 12),
                  Padding(
                    padding: EdgeInsets.only(left: canBack ? 8 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              color: Colors.white.withAlpha(220),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: CurvedBody(
              padding: padding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

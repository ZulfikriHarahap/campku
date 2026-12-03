import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campku/shared/widgets/curved_layout.dart';

import 'package:campku/shared/theme/app_theme.dart';
import 'package:campku/shared/widgets/photo_permission.dart';
import 'package:campku/shared/data/destinations_data.dart';
import 'package:campku/shared/data/camp_data.dart';
import 'package:campku/shared/data/tent_data.dart';
import 'package:campku/shared/data/booking_data.dart';
import 'package:campku/shared/services/booking_service.dart';
import 'package:campku/user/screens/booking/ticket_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.destination,
    required this.camp,
    required this.tent,
    required this.checkIn,
    required this.nights,
  });

  final Destination destination;
  final Camp camp;
  final TentType tent;
  final DateTime checkIn;
  final int nights;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _processing = false;
  Uint8List? _proof;
  bool _proofMissing = false;

  static const _danaNumber = '082267793259';

  int get _total => widget.tent.price * widget.nights;

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickProof() async {
    if (!await askPhotoPermission(context, purpose: 'memilih bukti pembayaran')) {
      return;
    }
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 75,
      );
      if (file == null) return; // dibatalkan
      final bytes = await file.readAsBytes();
      if (bytes.length > kMaxPhotoBytes) {
        _toast('Ukuran foto terlalu besar (maks. 600 KB). Pilih foto lain.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _proof = bytes;
        _proofMissing = false;
      });
    } catch (e) {
      debugPrint('PaymentScreen._pickProof: $e');
      if (mounted) _toast('Gagal membuka galeri. Coba lagi.');
    }
  }

  Future<void> _pay() async {
    final proof = _proof;
    if (proof == null) {
      setState(() => _proofMissing = true);
      return;
    }
    setState(() => _processing = true);

    try {
      final booking = await BookingService.instance.createWithProof(
        destinationName: widget.destination.name,
        camp: widget.camp,
        tent: widget.tent,
        checkIn: widget.checkIn,
        nights: widget.nights,
        proof: proof,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TicketScreen(booking: booking, justPaid: true),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      _toast(e is StateError ? e.message : '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CurvedListView(
        title: 'Pembayaran',
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text('Ringkasan pesanan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: 12),
          _summaryCard(),
          const SizedBox(height: 24),
          Text('Metode pembayaran',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: 12),
          _methodsCard(),
          const SizedBox(height: 24),
          Text('Bukti pembayaran',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: 12),
          _proofPicker(),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _processing ? null : _pay,
            icon: _processing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.payments_outlined),
            label: Text(_processing ? 'Mengirim...' : 'Kirim & Bayar'),
          ),
        ],
      ),
    );
  }

  Widget _methodsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          _method(
            icon: Icons.account_balance_wallet_outlined,
            name: 'DANA',
            detail: _danaNumber,
            copyable: true,
          ),
          const Divider(height: 20, color: kBorder),
          _method(
            icon: Icons.account_balance_outlined,
            name: 'Bank Sumut',
            detail: 'Belum tersedia',
          ),
          const Divider(height: 20, color: kBorder),
          _method(
            icon: Icons.qr_code_2_outlined,
            name: 'QRIS',
            detail: 'Belum tersedia',
          ),
        ],
      ),
    );
  }

  Widget _method({
    required IconData icon,
    required String name,
    required String detail,
    bool copyable = false,
  }) {
    return Row(
      children: [
        Icon(icon, color: copyable ? kPrimary : kTextMuted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: copyable ? kTextDark : kTextMuted,
                ),
              ),
              Text(
                detail,
                style: TextStyle(
                  color: copyable ? kTextDark : kTextMuted,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
        if (copyable)
          IconButton(
            tooltip: 'Salin nomor',
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: detail));
              _toast('Nomor DANA disalin');
            },
          ),
      ],
    );
  }

  Widget _proofPicker() {
    final bytes = _proof;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: GestureDetector(
            onTap: _processing ? null : _pickProof,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 140, maxHeight: 320),
              decoration: BoxDecoration(
                color: kBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _proofMissing ? kError : kBorder,
                ),
              ),
              child: bytes == null
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long_outlined,
                              size: 40, color: kPrimary),
                          SizedBox(height: 8),
                          Text('Ketuk untuk memilih foto bukti',
                              style: TextStyle(color: kTextMuted)),
                        ],
                      ),
                    )
                  : Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _processing ? null : _pickProof,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(bytes == null ? 'Pilih bukti dari galeri' : 'Ganti bukti'),
        ),
        if (_proofMissing)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Bukti pembayaran wajib diunggah.',
              style: TextStyle(color: kError, fontSize: 12.5),
            ),
          ),
      ],
    );
  }

  Widget _summaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Destinasi', widget.destination.name),
          _row('Camp', widget.camp.name),
          _row('Tipe tenda', widget.tent.name),
          _row('Check-in', Booking.formatDate(widget.checkIn)),
          _row('Jumlah malam', '${widget.nights} malam'),
          const Divider(height: 24, color: kBorder),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Total harga',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Booking.formatRupiah(_total),
                style: const TextStyle(
                  color: kAccentText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kTextMuted)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

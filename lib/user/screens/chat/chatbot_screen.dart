import 'dart:async';

import 'package:flutter/material.dart';

import 'package:campku/user/services/chatbot_service.dart';
import 'package:campku/shared/theme/app_theme.dart';

class _ChatMessage {
  const _ChatMessage(this.text, {required this.fromUser});

  final String text;
  final bool fromUser;
}

/// Layar percakapan dengan asisten CampKu (chatbot berbasis aturan).
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  static const _suggestions = [
    '5 orang budget 1 juta',
    'Rekomendasi gunung',
    'Rekomendasi danau',
  ];

  final _session = ChatbotSession();
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_ChatMessage>[
    const _ChatMessage(
      'Halo! Saya asisten CampKu. Ceritakan rencanamu, misalnya '
      '**"5 orang budget 1 juta"** atau '
      '**"kami lima orang mau ke danau, bawa seratus ribu"**, untuk saya '
      'carikan tenda yang cocok.',
      fromUser: false,
    ),
  ];
  bool _typing = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _typing) return;
    _controller.clear();

    setState(() {
      _messages.add(_ChatMessage(text, fromUser: true));
      _typing = true;
    });
    _scrollToEnd();

    // Jeda minimal supaya terasa seperti sedang mengetik. Jika aturan tidak
    // paham, jawaban menunggu Gemini (maksimal 10 detik).
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 450));
    String answer;
    try {
      answer = await ChatbotService.replyAsync(text, session: _session);
    } catch (e) {
      debugPrint('ChatbotScreen: $e');
      answer = 'Maaf, terjadi kesalahan saat menyusun jawaban. Coba lagi.';
    }
    await minDelay;
    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage(answer, fromUser: false));
      _typing = false;
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: const Text('Asisten CampKu'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: _messages.length + (_typing ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == _messages.length) return const _TypingBubble();
                  return _Bubble(message: _messages[i]);
                },
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(_suggestions[i]),
                  onPressed: _typing ? null : () => _send(_suggestions[i]),
                ),
              ),
            ),
            _inputBar(),
          ],
        ),
      ),
    );
  }

  Widget _inputBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tulis pertanyaanmu...',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: kBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: kBorder),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filled(
            tooltip: 'Kirim',
            onPressed: _typing ? null : _send,
            style: IconButton.styleFrom(backgroundColor: kPrimary),
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final user = message.fromUser;
    final color = user ? Colors.white : kTextDark;
    final base = TextStyle(
      color: color,
      fontSize: 14.5,
      height: 1.4,
      fontFamily: 'Poppins',
    );

    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        decoration: BoxDecoration(
          color: user ? kPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(user ? 16 : 4),
            bottomRight: Radius.circular(user ? 4 : 16),
          ),
          border: user ? null : Border.all(color: kBorder),
        ),
        child: SelectableText.rich(
          TextSpan(children: _spans(message.text, base)),
        ),
      ),
    );
  }

  /// Teks di antara tanda `**` ditampilkan tebal.
  List<InlineSpan> _spans(String text, TextStyle base) {
    final parts = text.split('**');
    return [
      for (var i = 0; i < parts.length; i++)
        TextSpan(
          text: parts[i],
          style: i.isOdd ? base.copyWith(fontWeight: FontWeight.w700) : base,
        ),
    ];
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: const Text(
          'Mengetik...',
          style: TextStyle(color: kTextMuted, fontSize: 13),
        ),
      ),
    );
  }
}

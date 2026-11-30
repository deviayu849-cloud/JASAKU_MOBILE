import 'dart:math';
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/ai_chat_turn.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'order_page.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _turns = <AiChatTurn>[];
  String? _conversationId;
  String? _error;
  bool _loading = true;
  bool _sending = false;
  bool get _hasPending =>
      _turns.isNotEmpty && _turns.last.status != 'completed';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final (id, turns) = await ApiService.getLatestAiChat();
      if (!mounted) return;
      setState(() {
        _conversationId = id;
        _turns
          ..clear()
          ..addAll(turns);
        if (_hasPending) {
          _error = 'Pesan terakhir belum selesai. Coba kirim ulang.';
        }
        _loading = false;
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  String _errorMessage(Object error) => error is ApiException
      ? error.message
      : 'Percakapan tidak dapat dimuat. Coba lagi nanti.';

  String _requestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }

  Future<void> _send() async {
    if (_sending || _loading) return;
    if (!_hasPending) {
      final message = _input.text.trim();
      if (message.isEmpty) return;
      setState(() {
        _turns.add(AiChatTurn(
            requestId: _requestId(), message: message, status: 'processing'));
        _input.clear();
      });
    }
    final pending = _turns.last;
    setState(() {
      _sending = true;
      _error = null;
    });
    _scrollToBottom();
    try {
      _conversationId ??= await ApiService.createAiConversation();
      final reply = await ApiService.sendAiMessage(_conversationId!, pending);
      if (!mounted) return;
      setState(() => _turns[_turns.length - 1] = reply);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  void _newChat() {
    setState(() {
      _conversationId = null;
      _turns.clear();
      _error = null;
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final canCompose = !_loading && !_sending && !_hasPending && _error == null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tanya Asisten AI'),
        actions: [
          IconButton(
              tooltip: 'Percakapan baru',
              onPressed: _loading || _sending ? null : _newChat,
              icon: const Icon(Icons.add_comment_outlined)),
        ],
      ),
      body: SafeArea(
          top: false,
          child: Column(children: [
            Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(16),
                        itemCount: _turns.length + 1,
                        itemBuilder: (context, index) => index == 0
                            ? const Padding(
                                padding: EdgeInsets.only(bottom: 20),
                                child: Text(
                                    'Ceritakan kendala AC atau gadgetmu. Saya bantu memilih layanan yang sesuai.',
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        height: 1.5)))
                            : _turnView(_turns[index - 1]),
                      )),
            if (_sending)
              const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Asisten sedang menjawab...'),
                  ])),
            if (_error != null)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(_error!,
                            style: const TextStyle(color: AppColors.danger)),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                                onPressed: _sending
                                    ? null
                                    : (_hasPending ? _send : _load),
                                child: const Text('Coba lagi'))),
                      ])),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border))),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: TextField(
                  controller: _input,
                  enabled: canCompose,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration:
                      const InputDecoration(hintText: 'Tulis keluhanmu...'),
                  onChanged: (_) => setState(() {}),
                )),
                const SizedBox(width: 8),
                IconButton.filled(
                    tooltip: 'Kirim pesan',
                    onPressed: canCompose && _input.text.trim().isNotEmpty
                        ? _send
                        : null,
                    icon: const Icon(Icons.send_rounded)),
              ]),
            ),
          ])),
    );
  }

  Widget _turnView(AiChatTurn turn) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(left: 32, bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Text(turn.message,
                style: const TextStyle(color: Colors.white, height: 1.5)),
          )),
      if (turn.reply != null)
        Container(
          margin: const EdgeInsets.only(right: 24, bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.lg)),
          child:
              SelectableText(turn.reply!, style: const TextStyle(height: 1.5)),
        ),
      for (final service in turn.services)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(service.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(formatRupiah(service.price)),
                    const SizedBox(height: 10),
                    FilledButton.tonal(
                      onPressed: () =>
                          Navigator.of(context).push<void>(MaterialPageRoute(
                              builder: (_) => Scaffold(
                                    appBar: AppBar(
                                        title: const Text('Booking Layanan')),
                                    body:
                                        OrderPage(initialServiceId: service.id),
                                  ))),
                      child: const Text('Lanjut Booking'),
                    ),
                  ])),
        ),
      const SizedBox(height: 8),
    ]);
  }
}

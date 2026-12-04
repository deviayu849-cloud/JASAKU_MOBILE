import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'order_page.dart';

/// Model layanan yang direkomendasikan chatbot dari hasil diagnosa keluhan.
class ChatbotRecommendedService {
  const ChatbotRecommendedService({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.durationMinutes,
    required this.description,
  });

  final int id;
  final String name;
  final String category;
  final double price;
  final int durationMinutes;
  final String description;

  factory ChatbotRecommendedService.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawPrice = json['price'];
    final rawDuration = json['duration_minutes'];
    return ChatbotRecommendedService(
      id: rawId is int ? rawId : (int.tryParse('$rawId') ?? 0),
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'AC',
      price: rawPrice is num
          ? rawPrice.toDouble()
          : (double.tryParse('$rawPrice') ?? 0),
      durationMinutes: rawDuration is int
          ? rawDuration
          : (int.tryParse('$rawDuration') ?? 60),
      description: json['description']?.toString() ?? '',
    );
  }
}

/// Model tombol aksi cepat yang dikembalikan oleh CustomerChatbotService Web.
class ChatbotAction {
  const ChatbotAction({
    required this.label,
    required this.url,
    required this.target,
    this.params = const {},
  });

  final String label;
  final String url;
  final String target;
  final Map<String, dynamic> params;

  factory ChatbotAction.fromJson(Map<String, dynamic> json) {
    final rawParams = json['params'];
    return ChatbotAction(
      label: json['label']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      target: json['target']?.toString() ?? 'services',
      params: rawParams is Map
          ? Map<String, dynamic>.from(rawParams)
          : const {},
    );
  }
}

/// Model satu pesan dalam riwayat chat Asisten JASAKU.
class ChatbotMessage {
  const ChatbotMessage({
    required this.isUser,
    required this.text,
    this.recommendedServices = const [],
    this.actions = const [],
    this.suggestions = const [],
    this.source = 'local',
  });

  final bool isUser;
  final String text;
  final List<ChatbotRecommendedService> recommendedServices;
  final List<ChatbotAction> actions;
  final List<String> suggestions;
  final String source;
}

/// Penyimpanan sesi percakapan (setara sessionStorage di Web, maks 30 pesan).
class JasakuChatbotStore {
  static const List<String> defaultSuggestions = [
    'AC Tidak Dingin',
    'Layanan Jasa AC',
    'Layanan Jasa Gadget',
    'Daftar Teknisi',
    'Cek Pesanan Saya',
    'Cek Tagihan',
  ];

  static final Map<String, List<ChatbotMessage>> _sessions = {};

  static String _key(int? userId) => 'user_${userId ?? 0}';

  static List<ChatbotMessage> getHistory({
    int? userId,
    required String userName,
  }) {
    final key = _key(userId);
    final existing = _sessions[key];
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final initial = [_greetingMessage(userName)];
    _sessions[key] = initial;
    return initial;
  }

  static void saveHistory(int? userId, List<ChatbotMessage> messages) {
    final key = _key(userId);
    final trimmed = messages.length > 30
        ? messages.sublist(messages.length - 30)
        : List<ChatbotMessage>.from(messages);
    _sessions[key] = trimmed;
  }

  static List<ChatbotMessage> reset({
    int? userId,
    required String userName,
  }) {
    final key = _key(userId);
    final fresh = [_greetingMessage(userName)];
    _sessions[key] = fresh;
    return fresh;
  }

  static ChatbotMessage _greetingMessage(String userName) {
    final displayName = userName.trim().isEmpty ? 'Pelanggan' : userName.trim();
    return ChatbotMessage(
      isUser: false,
      text:
          'Halo, $displayName! Saya JASAKU Assistant.\nCeritakan kendala AC atau gadget Anda (misal: "AC saya tiba-tiba gk dingin") agar saya jelaskan kemungkinan penyebab dan layanan yang tepat, atau pilih topik cepat di bawah.',
      actions: const [],
      suggestions: defaultSuggestions,
    );
  }
}

/// Floating Launcher Button persis Web (`.jk-chat-fab`: JS + Asisten + dot online).
class JasakuChatbotFab extends StatelessWidget {
  const JasakuChatbotFab({
    super.key,
    required this.onTap,
    this.isOpen = false,
  });

  final VoidCallback onTap;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 50,
            padding: isOpen
                ? const EdgeInsets.symmetric(horizontal: 14)
                : const EdgeInsets.fromLTRB(9, 0, 16, 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
              ),
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: isOpen
                  ? const [
                      Icon(Icons.close_rounded, color: Colors.white, size: 22),
                    ]
                  : [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.2),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'JS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Asisten',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
            ),
          ),
          if (!isOpen)
            Positioned(
              top: 2,
              right: 4,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF10B981),
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Membuka jendela chat mengambang Asisten JASAKU (persis popup Web).
Future<void> showJasakuChatbotModal(
  BuildContext context, {
  required String userName,
  int? userId,
  void Function(ChatbotAction action)? onActionTap,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (sheetContext) {
      final viewInsets = MediaQuery.of(sheetContext).viewInsets;
      final screenH = MediaQuery.of(sheetContext).size.height;
      return Padding(
        padding: EdgeInsets.only(
          left: 10,
          right: 10,
          bottom: viewInsets.bottom + 12,
          top: 48,
        ),
        child: SizedBox(
          height: (screenH * 0.78).clamp(420.0, 640.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: JasakuChatbotPanel(
              userName: userName,
              userId: userId,
              isModal: true,
              onClose: () => Navigator.of(sheetContext).pop(),
              onActionTap: (action) {
                Navigator.of(sheetContext).pop();
                onActionTap?.call(action);
              },
            ),
          ),
        ),
      );
    },
  );
}

/// Halaman penuh Asisten JASAKU (tetap kompatibel dengan AiChatScreen).
class AiChatScreen extends StatelessWidget {
  const AiChatScreen({
    super.key,
    this.userName = 'Pelanggan',
    this.userId,
    this.onActionTap,
  });

  final String userName;
  final int? userId;
  final void Function(ChatbotAction action)? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: JasakuChatbotPanel(
          userName: userName,
          userId: userId,
          isModal: false,
          onClose: () => Navigator.of(context).pop(),
          onActionTap: (action) {
            if (onActionTap != null) {
              Navigator.of(context).pop();
              onActionTap!(action);
            } else {
              _defaultHandleAction(context, action);
            }
          },
        ),
      ),
    );
  }

  void _defaultHandleAction(BuildContext context, ChatbotAction action) {
    if (action.target == 'booking_create') {
      final serviceId = action.params['service_id'] as int?;
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            backgroundColor: AppColors.bg(context),
            appBar: AppBar(title: const Text('Buat Pemesanan')),
            body: OrderPage(initialServiceId: serviceId),
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pop();
  }
}

/// Panel chat utama — replika persis Web `resources/views/customer/partials/chatbot.blade.php`.
class JasakuChatbotPanel extends StatefulWidget {
  const JasakuChatbotPanel({
    super.key,
    required this.userName,
    this.userId,
    this.isModal = true,
    this.onClose,
    this.onActionTap,
  });

  final String userName;
  final int? userId;
  final bool isModal;
  final VoidCallback? onClose;
  final void Function(ChatbotAction action)? onActionTap;

  @override
  State<JasakuChatbotPanel> createState() => _JasakuChatbotPanelState();
}

class _JasakuChatbotPanelState extends State<JasakuChatbotPanel> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _inputFocus = FocusNode();

  late List<ChatbotMessage> _messages;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _messages = List<ChatbotMessage>.from(
      JasakuChatbotStore.getHistory(
        userId: widget.userId,
        userName: widget.userName,
      ),
    );
    _scrollToBottom();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  List<String> get _activeSuggestions {
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (!_messages[i].isUser) {
        final s = _messages[i].suggestions;
        return s.isNotEmpty ? s : JasakuChatbotStore.defaultSuggestions;
      }
    }
    return JasakuChatbotStore.defaultSuggestions;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _resetChat() {
    if (_isBusy) return;
    setState(() {
      _messages = List<ChatbotMessage>.from(
        JasakuChatbotStore.reset(
          userId: widget.userId,
          userName: widget.userName,
        ),
      );
      _inputController.clear();
    });
    _scrollToBottom();
  }

  Future<void> _sendMessage(String rawText) async {
    final clean = rawText.trim();
    if (clean.isEmpty || _isBusy) return;

    // Kirim maks 6 pesan terakhir sebelum pesan baru agar AI paham konteks percakapan
    final recentHistory = _messages
        .skip(_messages.length > 6 ? _messages.length - 6 : 0)
        .map((m) => <String, String>{
              'sender': m.isUser ? 'user' : 'bot',
              'text': m.text.length > 500 ? m.text.substring(0, 500) : m.text,
            })
        .toList();

    setState(() {
      _isBusy = true;
      _inputController.clear();
      _messages.add(ChatbotMessage(isUser: true, text: clean));
    });
    JasakuChatbotStore.saveHistory(widget.userId, _messages);
    _scrollToBottom();

    try {
      final data = await ApiService.sendCustomerChatbotMessage(
        clean,
        history: recentHistory,
      );
      if (!mounted) return;

      final replyText = (data['reply']?.toString().trim().isNotEmpty ?? false)
          ? data['reply'].toString()
          : 'Maaf, saya belum bisa memproses pesan itu.';

      final recommendedRaw = (data['recommended_services'] as List?) ?? const [];
      final recommendedServices = recommendedRaw
          .whereType<Map>()
          .map((e) => ChatbotRecommendedService.fromJson(
              Map<String, dynamic>.from(e)))
          .where((s) => s.id > 0 && s.name.isNotEmpty)
          .toList();

      final actionsRaw = (data['actions'] as List?) ?? const [];
      final actions = actionsRaw
          .whereType<Map>()
          .map((e) => ChatbotAction.fromJson(Map<String, dynamic>.from(e)))
          .where((a) => a.label.isNotEmpty)
          .toList();

      final suggestionsRaw = (data['suggestions'] as List?) ?? const [];
      final suggestions = suggestionsRaw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final source = data['source']?.toString() ?? 'local';

      setState(() {
        _messages.add(
          ChatbotMessage(
            isUser: false,
            text: replyText,
            recommendedServices: recommendedServices,
            actions: actions,
            suggestions: suggestions.isNotEmpty
                ? suggestions
                : JasakuChatbotStore.defaultSuggestions,
            source: source,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          const ChatbotMessage(
            isUser: false,
            text:
                'Maaf, terjadi gangguan saat menghubungi asisten. Silakan coba lagi sebentar ya.',
            actions: [],
            suggestions: JasakuChatbotStore.defaultSuggestions,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
        JasakuChatbotStore.saveHistory(widget.userId, _messages);
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surfaceBg = isDark ? const Color(0xFF111827) : Colors.white;
    final messagesBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    final elevatedBg = isDark ? const Color(0xFF1A2234) : Colors.white;
    final borderCol = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

    return Material(
      color: surfaceBg,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceBg,
          border: widget.isModal ? Border.all(color: borderCol) : null,
          borderRadius: widget.isModal ? BorderRadius.circular(18) : null,
        ),
        child: Column(
          children: [
            // ── HEADER (Blue Gradient persis Web) ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'JS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Asisten JASAKU',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF34D399),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Online • Siap membantu',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _headerIconBtn(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Mulai ulang chat',
                    onTap: _resetChat,
                  ),
                  const SizedBox(width: 6),
                  if (widget.onClose != null)
                    _headerIconBtn(
                      icon: Icons.close_rounded,
                      tooltip: 'Tutup chat',
                      onTap: widget.onClose!,
                    ),
                ],
              ),
            ),

            // ── MESSAGES LIST ──
            Expanded(
              child: Container(
                color: messagesBg,
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(14),
                  itemCount: _messages.length + (_isBusy ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isBusy && index == _messages.length) {
                      return _typingBubble(elevatedBg, borderCol, isDark);
                    }
                    final msg = _messages[index];
                    return _messageRow(
                      msg: msg,
                      elevatedBg: elevatedBg,
                      borderCol: borderCol,
                      textPrimary: textPrimary,
                      isDark: isDark,
                    );
                  },
                ),
              ),
            ),

            // ── QUICK SUGGESTIONS CHIPS (persis Web `.jk-chat-suggestions`) ──
            if (_activeSuggestions.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                decoration: BoxDecoration(
                  color: surfaceBg,
                  border: Border(top: BorderSide(color: borderCol)),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _activeSuggestions.take(6).map((label) {
                    return InkWell(
                      onTap: _isBusy ? null : () => _sendMessage(label),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: elevatedBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

            // ── INPUT BAR (persis Web `.jk-chat-form`) ──
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: surfaceBg,
                border: Border(top: BorderSide(color: borderCol)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      focusNode: _inputFocus,
                      enabled: !_isBusy,
                      maxLength: 500,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) => _sendMessage(val),
                      style: TextStyle(fontSize: 13, color: textPrimary),
                      decoration: InputDecoration(
                        counterText: '',
                        isDense: true,
                        hintText: 'Ceritakan keluhan AC/gadget atau tanya...',
                        hintStyle: TextStyle(fontSize: 12.5, color: textMuted),
                        filled: true,
                        fillColor: elevatedBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: borderCol),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: borderCol),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFF3B82F6),
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Opacity(
                    opacity: _isBusy ? 0.55 : 1.0,
                    child: InkWell(
                      onTap: _isBusy
                          ? null
                          : () => _sendMessage(_inputController.text),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 17),
        ),
      ),
    );
  }

  Widget _messageRow({
    required ChatbotMessage msg,
    required Color elevatedBg,
    required Color borderCol,
    required Color textPrimary,
    required bool isDark,
  }) {
    final maxBubbleWidth = MediaQuery.of(context).size.width * 0.78;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
          child: Column(
            crossAxisAlignment:
                msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: msg.isUser
                    ? const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(14),
                          bottomLeft: Radius.circular(14),
                          bottomRight: Radius.circular(4),
                        ),
                      )
                    : BoxDecoration(
                        color: elevatedBg,
                        border: Border.all(color: borderCol),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(14),
                          bottomRight: Radius.circular(14),
                          bottomLeft: Radius.circular(4),
                        ),
                      ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!msg.isUser && msg.source == 'ai') ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1)
                              .withValues(alpha: isDark ? 0.18 : 0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFF6366F1)
                                .withValues(alpha: isDark ? 0.40 : 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 12,
                              color: isDark
                                  ? const Color(0xFFA5B4FC)
                                  : const Color(0xFF4F46E5),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Gemini AI',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFFA5B4FC)
                                    : const Color(0xFF4F46E5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    SelectableText(
                      msg.text,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: msg.isUser ? Colors.white : textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!msg.isUser && msg.recommendedServices.isNotEmpty) ...[
                const SizedBox(height: 8),
                ...msg.recommendedServices.map(
                  (svc) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: elevatedBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF3B82F6)
                            .withValues(alpha: isDark ? 0.35 : 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                svc.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Jasa ${svc.category}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatRupiah(svc.price)} • ±${svc.durationMinutes} menit',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                        if (svc.description.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            svc.description,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: InkWell(
                            onTap: () => widget.onActionTap?.call(
                              ChatbotAction(
                                label: 'Pesan ${svc.name}',
                                url: '',
                                target: 'booking_create',
                                params: {'service_id': svc.id},
                              ),
                            ),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF2563EB),
                                    Color(0xFF3B82F6),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Pesan Layanan Ini →',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (!msg.isUser && msg.actions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: msg.actions.map((action) {
                    return InkWell(
                      onTap: () => widget.onActionTap?.call(action),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF3B82F6)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '${action.label} →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _typingBubble(Color elevatedBg, Color borderCol, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: elevatedBg,
            border: Border.all(color: borderCol),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              topRight: Radius.circular(14),
              bottomRight: Radius.circular(14),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: _BouncingDots(
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _BouncingDots extends StatefulWidget {
  const _BouncingDots({required this.color});

  final Color color;

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final shift = (index * 0.18);
            final t = (_controller.value - shift) % 1.0;
            final scale = (t < 0.4)
                ? 0.6 + (t / 0.4) * 0.4
                : (t < 0.8)
                    ? 1.0 - ((t - 0.4) / 0.4) * 0.4
                    : 0.6;
            final opacity = 0.45 + (scale - 0.6) * 1.35;
            return Container(
              margin: EdgeInsets.only(right: index < 2 ? 4 : 0),
              child: Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity.clamp(0.4, 1.0),
                  child: Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

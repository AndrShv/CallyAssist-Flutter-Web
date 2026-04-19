import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_orbs.dart';
import '../widgets/cally_character.dart';
import '../widgets/glass_panel.dart';
import '../widgets/profile_menu.dart';
import '../widgets/chat_history_drawer.dart';
import '../services/api_service.dart';
import 'chats_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  final String userName;
  final String? userPhotoUrl;
  final String? initialChatId;

  const HomeScreen({
    super.key,
    required this.userName,
    this.userPhotoUrl,
    this.initialChatId,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  bool _isVoiceMode = true;
  bool _isProfileMenuOpen = false;
  bool _isListening = false;

  // ── Чат состояние ──────────────────────────────────────────────
  String? _activeChatId;
  String? _activeChatTitle;
  bool _isChatLoading = false;
  bool _isSending = false;
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _chats = [];

  // Polling — ждём ответа ассистента
  Timer? _pollTimer;
  int _pollAttempts = 0;
  static const int _maxPollAttempts = 12; // 12 * 2.5s = 30 секунд максимум
  int _lastMessageCount = 0;

  final TextEditingController _textController = TextEditingController();
  final FocusNode _textFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late AnimationController _pulseController;
  late AnimationController _charController;
  late Animation<double> _pulse;
  late Animation<double> _charFloat;

  @override
  void initState() {
    super.initState();

    _activeChatId = widget.initialChatId;

    _pulseController = AnimationController(
        duration: const Duration(seconds: 2), vsync: this)
      ..repeat();
    _pulse = Tween<double>(begin: 1.0, end: 1.3).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));

    _charController = AnimationController(
        duration: const Duration(seconds: 3), vsync: this)
      ..repeat(reverse: true);
    _charFloat = Tween<double>(begin: -8, end: 8).animate(
        CurvedAnimation(parent: _charController, curve: Curves.easeInOut));

    _loadChats();
    if (_activeChatId != null) {
      _loadMessagesForChat(_activeChatId!);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulseController.dispose();
    _charController.dispose();
    _textController.dispose();
    _textFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Загрузка чатов ─────────────────────────────────────────────

  Future<void> _loadChats() async {
    try {
      final userId = await ApiService.getUserId();
      if (userId == null) return;
      final chats = await ApiService.getAllChats(userId);
      if (mounted) {
        setState(() {
          _chats =
              chats.map((c) => Map<String, dynamic>.from(c as Map)).toList();
        });
      }
    } catch (e) {
      debugPrint('loadChats error: $e');
    }
  }

  // ── Загрузка сообщений ─────────────────────────────────────────

  Future<void> _loadMessagesForChat(String chatId,
      {bool silent = false}) async {
    if (!silent) setState(() => _isChatLoading = true);
    try {
      final msgs = await ApiService.getMessages(chatId);
      if (mounted) {
        setState(() {
          _messages =
              msgs.map((m) => Map<String, dynamic>.from(m as Map)).toList();
          _activeChatId = chatId;
          _isChatLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('loadMessages error: $e');
      if (mounted) setState(() => _isChatLoading = false);
    }
  }

  // ── Создать новый чат ─────────────────────────────────────────

  Future<void> _createNewChat() async {
    final userId = await ApiService.getUserId();
    if (userId == null) return;

    setState(() => _isChatLoading = true);
    try {
      final now = DateTime.now();
      final title =
          'Чат ${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} ${now.hour}:${now.minute.toString().padLeft(2, '0')}';

      final newChat = await ApiService.createChat(
        title: title,
        circumstances: 'ACTIVE',
        userId: userId,
      );

      final chatId = newChat['id'] as String;

      await _loadChats();

      if (mounted) {
        setState(() {
          _activeChatId = chatId;
          _activeChatTitle = title;
          _messages = [];
          _isChatLoading = false;
          _isVoiceMode = false; // переключаемся в текстовый режим
        });
        _textFocus.requestFocus();
      }
    } catch (e) {
      debugPrint('createNewChat error: $e');
      if (mounted) setState(() => _isChatLoading = false);
    }
  }

  // ── Переключиться на чат ────────────────────────────────────────

  Future<void> _switchToChat(String chatId) async {
    if (_activeChatId == chatId) return;
    _pollTimer?.cancel();
    setState(() {
      _isVoiceMode = false;
      _isSending = false;
    });
    await _loadMessagesForChat(chatId);
    _updateChatTitle(chatId);
  }

  void _updateChatTitle(String chatId) {
    final chat = _chats.firstWhere(
      (c) => c['id'] == chatId,
      orElse: () => {},
    );
    if (chat.isNotEmpty) {
      setState(() => _activeChatTitle = chat['title'] as String?);
    }
  }

  // ── Убедиться что есть активный чат (без создания нового) ──────

  Future<void> _ensureActiveChat() async {
    if (_activeChatId != null) return;

    setState(() => _isChatLoading = true);
    try {
      final userId = await ApiService.getUserId();
      if (userId == null) return;

      final chats = await ApiService.getAllChats(userId);

      if (chats.isNotEmpty) {
        // Берём самый свежий чат
        final latest = Map<String, dynamic>.from(chats.last as Map);
        final chatId = latest['id'] as String;
        await _loadMessagesForChat(chatId);
        _updateChatTitle(chatId);
      } else {
        // Нет чатов — создаём
        await _createNewChat();
      }
    } catch (e) {
      debugPrint('ensureActiveChat error: $e');
    } finally {
      if (mounted) setState(() => _isChatLoading = false);
    }
  }

  // ── Отправка сообщения ─────────────────────────────────────────

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isSending) return;
    if (_activeChatId == null) await _ensureActiveChat();
    if (_activeChatId == null) return;

    HapticFeedback.lightImpact();
    _textController.clear();

    // Оптимистично показываем сообщение юзера
    setState(() {
      _isSending = true;
      _messages.add({
        'message': text,
        'messageType': 'COMMAND',
        'createdAt': DateTime.now().toIso8601String(),
      });
      _lastMessageCount = _messages.length;
    });
    _scrollToBottom();

    try {
      await ApiService.sendMessage(
        chatId: _activeChatId!,
        message: text,
      );
      // Запускаем polling — ждём ответ ассистента
      _startPolling();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSending = false;
          _messages.add({
            'message': 'Ошибка отправки. Попробуй снова.',
            'messageType': 'ASSISTANT',
            'createdAt': DateTime.now().toIso8601String(),
          });
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ── Polling: ждём ответ от Gemini ──────────────────────────────

  void _startPolling() {
    _pollAttempts = 0;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) async {
      await _pollForAssistantReply();
    });
  }

  Future<void> _pollForAssistantReply() async {
    _pollAttempts++;

    if (_pollAttempts > _maxPollAttempts) {
      _stopPolling();
      if (mounted) setState(() => _isSending = false);
      return;
    }

    try {
      final msgs = await ApiService.getMessages(_activeChatId!);

      // Проверяем появился ли новый ответ ассистента
      final newMessages =
          msgs.map((m) => Map<String, dynamic>.from(m as Map)).toList();

      final hasNewAssistantMsg = newMessages.length > _lastMessageCount &&
          newMessages.last['messageType'] == 'ASSISTANT';

      if (hasNewAssistantMsg) {
        _stopPolling();
        if (mounted) {
          setState(() {
            _messages = newMessages;
            _isSending = false;
          });
          _scrollToBottom();
        }
      }
    } catch (e) {
      debugPrint('Poll error: $e');
    }
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  // ── Helpers ────────────────────────────────────────────────────

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(String? isoTime) {
    if (isoTime == null) return _currentTime();
    try {
      final dt = DateTime.parse(isoTime).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return _currentTime();
    }
  }

  String _currentTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'ДОБРОЕ УТРО';
    if (h < 18) return 'ДОБРЫЙ ДЕНЬ';
    return 'ДОБРЫЙ ВЕЧЕР';
  }

  void _toggleVoice() {
    setState(() => _isListening = !_isListening);
    HapticFeedback.mediumImpact();
  }

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.bgDeep,
      drawer: ChatHistoryDrawer(
        chats: _chats,
        activeChatId: _activeChatId,
        onNewChat: () async {
          Navigator.pop(context);
          await Future.delayed(const Duration(milliseconds: 200));
          await _createNewChat();
        },
        onOpenChat: (chatId) async {
          Navigator.pop(context);
          await _switchToChat(chatId);
        },
        onLogout: () async {
          await ApiService.logout();
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        },
      ),
      body: Stack(
        children: [
          const AnimatedOrbs(),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                    child:
                        _isVoiceMode ? _buildVoiceView() : _buildChatView()),
                _buildBottomBar(),
              ],
            ),
          ),
          if (_isProfileMenuOpen)
            ProfileMenu(
              userName: widget.userName,
              userPhotoUrl: widget.userPhotoUrl,
              onClose: () => setState(() => _isProfileMenuOpen = false),
              onLogout: () async {
                await ApiService.logout();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                );
              },
            ),
        ],
      ),
    );
  }

  // ── Top bar ────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _TopBarButton(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _HLine(width: 18),
                const SizedBox(height: 4),
                _HLine(width: 13),
                const SizedBox(height: 4),
                _HLine(width: 16),
              ],
            ),
          ),

          // Название активного чата или "Cally"
          Expanded(
            child: Center(
              child: Text(
                (!_isVoiceMode && _activeChatTitle != null)
                    ? _activeChatTitle!
                    : 'Cally',
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.3),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          Row(
            children: [
              _TopBarButton(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChatsScreen()),
                  );
                  _loadChats();
                },
                child: const Icon(Icons.chat_bubble_outline_rounded,
                    size: 16, color: AppTheme.textSecondary),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() => _isProfileMenuOpen = true);
                  HapticFeedback.lightImpact();
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: widget.userPhotoUrl == null
                        ? AppTheme.brandGradient
                        : null,
                    border: Border.all(
                        color: AppTheme.glassBorderMid, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      widget.userName.isNotEmpty
                          ? widget.userName[0].toUpperCase()
                          : 'A',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Voice view ─────────────────────────────────────────────────

  Widget _buildVoiceView() {
    return Column(
      children: [
        const Spacer(),
        AnimatedOpacity(
          opacity: _isListening ? 0 : 1,
          duration: const Duration(milliseconds: 300),
          child: Column(
            children: [
              Text(_getGreeting(),
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textTertiary,
                      letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Text(widget.userName,
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.5)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AnimatedBuilder(
          animation: _charFloat,
          builder: (_, child) =>
              Transform.translate(offset: Offset(0, _charFloat.value), child: child),
          child: const CallyCharacter(size: 200),
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _isListening
              ? _buildListeningWave()
              : const Text('Скажи "Hey Cally"',
                  key: ValueKey('hint'),
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.textTertiary)),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildTasksCard(),
        ),
        const SizedBox(height: 12),
        _buildVoiceButton(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildListeningWave() {
    return Row(
      key: const ValueKey('wave'),
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) {
            final phase = (i / 5) * 6.28;
            final h = 8 +
                16 *
                    (0.5 +
                        0.5 *
                            ((_pulseController.value * 6.28 + phase) %
                                6.28 /
                                6.28));
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 3,
              height: h.clamp(6, 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: AppTheme.brandGradient,
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildVoiceButton() {
    return GestureDetector(
      onTap: _toggleVoice,
      child: SizedBox(
        width: 70,
        height: 70,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_isListening)
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) => Transform.scale(
                  scale: _pulse.value,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.purple.withOpacity(0.3)),
                    ),
                  ),
                ),
              ),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.brandGradient,
                boxShadow: [
                  BoxShadow(
                      color: AppTheme.purple.withOpacity(0.5),
                      blurRadius: 24)
                ],
              ),
              child: Icon(
                  _isListening ? Icons.stop_rounded : Icons.mic_none_rounded,
                  color: Colors.white,
                  size: 26),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksCard() {
    final tasks = [
      {
        'color': AppTheme.purpleLight,
        'text': 'Встреча с Андреем и Катей',
        'time': '14:00'
      },
      {'color': AppTheme.cyan, 'text': 'Созвон команды', 'time': '16:30'},
      {
        'color': AppTheme.teal,
        'text': 'День рождения Сергея 🎂',
        'time': 'весь день'
      },
    ];
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('СЕГОДНЯ',
              style: TextStyle(
                  fontSize: 10,
                  color: AppTheme.textHint,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ...tasks.map((t) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: t['color'] as Color)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(t['text'] as String,
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary))),
                    Text(t['time'] as String,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.textHint)),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ── Chat view ──────────────────────────────────────────────────

  Widget _buildChatView() {
    if (_isChatLoading) {
      return const Center(
        child: CircularProgressIndicator(
            color: AppTheme.purpleLight, strokeWidth: 2),
      );
    }

    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? const _EmptyMessages()
              : ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (_, i) {
                    // Последний элемент — typing indicator
                    if (_isSending && i == _messages.length) {
                      return const _TypingIndicator();
                    }
                    final msg = _messages[i];
                    final isUser = msg['messageType'] == 'COMMAND';
                    return _MessageBubble(
                      message: msg['message'] as String? ?? '',
                      isUser: isUser,
                      time: _formatTime(msg['createdAt'] as String?),
                    );
                  },
                ),
        ),
        _buildTextInput(),
      ],
    );
  }

  Widget _buildTextInput() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          14, 8, 14, MediaQuery.of(context).viewInsets.bottom + 14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0x0DFFFFFF),
          border: Border.all(color: AppTheme.glassBorder, width: 0.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                focusNode: _textFocus,
                enabled: !_isSending,
                style: const TextStyle(
                    fontSize: 15, color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: _isSending ? 'Cally отвечает...' : 'Написать Cally...',
                  hintStyle: const TextStyle(
                      color: AppTheme.textHint, fontSize: 15),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
                onSubmitted: _isSending ? null : (_) => _sendMessage(_textController.text),
                maxLines: null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: _isSending
                    ? null
                    : () => _sendMessage(_textController.text),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _isSending ? null : AppTheme.brandGradient,
                    color: _isSending ? const Color(0x20FFFFFF) : null,
                  ),
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.purpleLight),
                        )
                      : const Icon(Icons.arrow_upward_rounded,
                          color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────

  Widget _buildBottomBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: const Color(0x0DFFFFFF),
        border: Border.all(color: AppTheme.glassBorder, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeTab(
            label: 'Голос',
            icon: Icons.mic_none_rounded,
            selected: _isVoiceMode,
            onTap: () {
              _stopPolling();
              setState(() => _isVoiceMode = true);
            },
          ),
          _ModeTab(
            label: 'Текст',
            icon: Icons.chat_bubble_outline_rounded,
            selected: !_isVoiceMode,
            onTap: () async {
              setState(() => _isVoiceMode = false);
              await _ensureActiveChat();
              Future.delayed(
                const Duration(milliseconds: 100),
                () => _textFocus.requestFocus(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Widgets ───────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        duration: const Duration(milliseconds: 1200), vsync: this)
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle, gradient: AppTheme.brandGradient),
            alignment: Alignment.center,
            child: const Text('C',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0x0DFFFFFF),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(color: AppTheme.glassBorder, width: 0.5),
            ),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final delay = i / 3;
                  final t = (_ctrl.value - delay).clamp(0.0, 1.0);
                  final opacity = (0.3 + 0.7 * (t < 0.5 ? t * 2 : (1 - t) * 2)).clamp(0.3, 1.0);
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 6, height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.purpleLight.withOpacity(opacity),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String message;
  final bool isUser;
  final String time;

  const _MessageBubble({
    required this.message,
    required this.isUser,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, gradient: AppTheme.brandGradient),
              alignment: Alignment.center,
              child: const Text('C',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isUser ? AppTheme.brandGradient : null,
                    color: isUser ? null : const Color(0x0DFFFFFF),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    border: isUser
                        ? null
                        : Border.all(
                            color: AppTheme.glassBorder, width: 0.5),
                  ),
                  child: Text(message,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: isUser
                              ? Colors.white
                              : AppTheme.textSecondary)),
                ),
                if (time.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(time,
                        style: const TextStyle(
                            fontSize: 10, color: AppTheme.textHint)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  const _EmptyMessages();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('👋', style: TextStyle(fontSize: 48)),
          SizedBox(height: 12),
          Text('Привет! Я Cally',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary)),
          SizedBox(height: 6),
          Text('Напиши мне что-нибудь',
              style: TextStyle(fontSize: 14, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}

class _TopBarButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _TopBarButton({required this.child, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: AppTheme.glassWhite,
          border: Border.all(color: AppTheme.glassBorder, width: 0.5),
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _HLine extends StatelessWidget {
  final double width;
  const _HLine({required this.width});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: width, height: 1.5,
      decoration: BoxDecoration(
        color: AppTheme.textSecondary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _ModeTab({required this.label, required this.icon,
      required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: selected ? AppTheme.brandGradient : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16,
                color: selected ? Colors.white : AppTheme.textTertiary),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                    color: selected ? Colors.white : AppTheme.textTertiary)),
          ],
        ),
      ),
    );
  }
}

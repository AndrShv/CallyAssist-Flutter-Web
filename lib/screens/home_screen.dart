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
  String? _activeChatId;
  bool _isChatLoading = false;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _textFocus = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late AnimationController _pulseController;
  late AnimationController _charController;
  late Animation<double> _pulse;
  late Animation<double> _charFloat;
  List<Map<String, dynamic>> _chats = [];
  final List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _activeChatId = widget.initialChatId;
    _pulseController =
        AnimationController(duration: const Duration(seconds: 2), vsync: this)
          ..repeat();
    _pulse = Tween<double>(begin: 1.0, end: 1.3).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
    _charController =
        AnimationController(duration: const Duration(seconds: 3), vsync: this)
          ..repeat(reverse: true);
    _charFloat = Tween<double>(begin: -8, end: 8).animate(
        CurvedAnimation(parent: _charController, curve: Curves.easeInOut));
    _loadChats();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _charController.dispose();
    _textController.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    try {
      final userId = await ApiService.getUserId();
      if (userId == null) return;

      final chats = await ApiService.getAllChats(userId);

      setState(() {
        _chats = chats.map((c) => Map<String, dynamic>.from(c as Map)).toList();
      });
    } catch (e) {
      debugPrint('loadChats error: $e');
    }
  }

  Future<void> _loadMessagesForChat(String chatId) async {
    try {
      setState(() => _isChatLoading = true);

      final history = await ApiService.getMessages(chatId);

      setState(() {
        _messages.clear();
        for (var item in history) {
          _messages.add({
            'role': item['messageType'] == 'ASSISTANT' ? 'assistant' : 'user',
            'text': item['message'] ?? '',
            'time': _formatTime(item['createdAt'] as String?),
          });
        }
        _activeChatId = chatId;
      });
    } catch (e) {
      debugPrint('loadMessages error: $e');
    } finally {
      setState(() => _isChatLoading = false);
    }
  }

  void _toggleVoice() {
    setState(() => _isListening = !_isListening);
    HapticFeedback.mediumImpact();
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    if (_activeChatId == null) {
      await _ensureActiveChat();
    }

    if (_activeChatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Чат не создан")),
      );
      return;
    }
    HapticFeedback.lightImpact();

    setState(() {
      _messages.add({'role': 'user', 'text': text, 'time': _currentTime()});
      _textController.clear();
    });

    try {
      if (_activeChatId == null) {
        await _ensureActiveChat();
      }

      if (_activeChatId == null) {
        throw Exception("Chat not created");
      }

      await ApiService.sendMessage(
        chatId: _activeChatId!,
        message: text,
      );

      await Future.delayed(const Duration(seconds: 2));

      final updatedHistory = await ApiService.getMessages(_activeChatId!);

      if (mounted && updatedHistory.isNotEmpty) {
        setState(() {
          _messages.clear();
          for (var item in updatedHistory) {
            _messages.add({
              'role': item['messageType'] == 'ASSISTANT' ? 'assistant' : 'user',
              'text': item['message'] ?? '',
              'time': _formatTime(item['createdAt'] as String?),
            });
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _ensureActiveChat() async {
    if (_activeChatId != null) return;

    setState(() => _isChatLoading = true);

    try {
      final userId = await ApiService.getUserId();
      if (userId == null) {
        debugPrint("❌ USER ID NULL — нельзя создать чат");
        return;
      }
      final chats = await ApiService.getAllChats(userId);

      if (chats.isNotEmpty) {
        final latest = Map<String, dynamic>.from(chats.last as Map);
        _activeChatId = latest['id'] as String;

        final history = await ApiService.getMessages(_activeChatId!);
        if (mounted && history.isNotEmpty) {
          setState(() {
            _messages.clear();
            for (var item in history) {
              _messages.add({
                'role':
                    item['messageType'] == 'ASSISTANT' ? 'assistant' : 'user',
                'text': item['message'] ?? '',
                'time': _formatTime(item['createdAt'] as String?),
              });
            }
          });
        }
      } else {
        final newChat = await ApiService.createChat(
          title: 'Чат ${DateTime.now().day}.${DateTime.now().month}',
          circumstances: 'ACTIVE',
          userId: userId,
        );
        _activeChatId = newChat['id'] as String;
      }
    } catch (e) {
      debugPrint('Error ensuring active chat: $e');
    } finally {
      if (mounted) setState(() => _isChatLoading = false);
    }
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

  @override
  Widget build(BuildContext context) {
    print("HOME BUILD");

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.bgDeep,
      drawer: ChatHistoryDrawer(
        chats: _chats,
        onNewChat: () async {
          Navigator.pop(context);

          await Future.delayed(const Duration(milliseconds: 200));

          final userId = await ApiService.getUserId();
          if (userId == null) return;

          final newChat = await ApiService.createChat(
            title: 'Новый чат',
            circumstances: 'ACTIVE',
            userId: userId,
          );
          print("NEW CHAT RESPONSE: $newChat");

          await _loadChats();

          final chatId = newChat['id'] as String;
          await _loadMessagesForChat(chatId);
        },
        onOpenChat: (chatId) async {
          Navigator.pop(context);
          await _loadMessagesForChat(chatId);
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
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            const SizedBox(height: 10),
            Expanded(
              child: _isVoiceMode ? _buildVoiceView() : _buildChatView(),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _TopBarButton(
            onTap: () {
              Scaffold.of(context).openDrawer();
            },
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
          const Text('Cally',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.3)),
          Row(
            children: [
              // Chats icon
              _TopBarButton(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChatsScreen()),
                ),
                child: const Icon(Icons.chat_bubble_outline_rounded,
                    size: 16, color: AppTheme.textSecondary),
              ),
              const SizedBox(width: 8),
              // Profile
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
                    border:
                        Border.all(color: AppTheme.glassBorderMid, width: 1.5),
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
          builder: (_, child) => Transform.translate(
              offset: Offset(0, _charFloat.value), child: child),
          child: const CallyCharacter(size: 200),
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _isListening
              ? _buildListeningWave()
              : const Text('Скажи "Hey Cally"',
                  key: ValueKey('hint'),
                  style: TextStyle(fontSize: 13, color: AppTheme.textTertiary)),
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
                      border:
                          Border.all(color: AppTheme.purple.withOpacity(0.3)),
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
                      color: AppTheme.purple.withOpacity(0.5), blurRadius: 24)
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
                                fontSize: 13, color: AppTheme.textSecondary))),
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
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length,
            itemBuilder: (_, i) => _buildMessage(_messages[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _buildTextInput(),
        ),
      ],
    );
  }

  Widget _buildMessage(Map<String, dynamic> msg) {
    final isUser = msg['role'] == 'user';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const SizedBox(
                width: 28, height: 28, child: CallyCharacter(size: 28)),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: isUser ? AppTheme.brandGradient : null,
                color: isUser ? null : AppTheme.glassWhite,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                border: isUser
                    ? null
                    : Border.all(color: AppTheme.glassBorder, width: 0.5),
              ),
              child: Text(msg['text'] as String,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: isUser ? Colors.white : AppTheme.textSecondary)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextInput() {
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              focusNode: _textFocus,
              style: const TextStyle(fontSize: 15, color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Напиши что-нибудь...',
                hintStyle: TextStyle(color: AppTheme.textHint, fontSize: 15),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: _sendMessage,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _sendMessage(_textController.text),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.brandGradient,
              ),
              child: const Icon(Icons.arrow_upward_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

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
              onTap: () => setState(() => _isVoiceMode = true)),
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

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'ДОБРОЕ УТРО';
    if (h < 18) return 'ДОБРЫЙ ДЕНЬ';
    return 'ДОБРЫЙ ВЕЧЕР';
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
        width: 36,
        height: 36,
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
      width: width,
      height: 1.5,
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

  const _ModeTab(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});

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
            Icon(icon,
                size: 16,
                color: selected ? Colors.white : AppTheme.textTertiary),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected ? Colors.white : AppTheme.textTertiary)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ChatHistoryDrawer extends StatelessWidget {
  final List<Map<String, dynamic>> chats;
  final String? activeChatId;
  final VoidCallback onNewChat;
  final Function(String chatId) onOpenChat;
  final VoidCallback onLogout;

  const ChatHistoryDrawer({
    super.key,
    required this.chats,
    this.activeChatId,
    required this.onNewChat,
    required this.onOpenChat,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      width: MediaQuery.of(context).size.width * 0.82,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xF00A0A0F),
          border: Border(
            right: BorderSide(color: AppTheme.glassBorder, width: 0.5),
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Row(
                  children: [
                    const Text(
                      'История',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Spacer(),
                    // Logout button
                    GestureDetector(
                      onTap: onLogout,
                      child: Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          color: AppTheme.glassWhite,
                          border: Border.all(color: AppTheme.glassBorder, width: 0.5),
                        ),
                        child: const Icon(Icons.logout_rounded,
                            size: 14, color: AppTheme.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),

              // New chat button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: GestureDetector(
                  onTap: onNewChat,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: AppTheme.brandGradient,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Новый чат',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // Section label
              if (chats.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: Text(
                    'ЧАТЫ',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppTheme.textHint,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

              // Chats list
              Expanded(
                child: chats.isEmpty
                    ? const Center(
                        child: Text(
                          'Нет чатов',
                          style: TextStyle(
                              fontSize: 14, color: AppTheme.textHint),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: chats.length,
                        // Показываем новые чаты сверху
                        itemBuilder: (_, i) {
                          final reversed = chats.length - 1 - i;
                          final chat = chats[reversed];
                          final chatId = chat['id'] as String? ?? '';
                          final isActive = chatId == activeChatId;
                          return _ChatItem(
                            title: chat['title'] as String? ?? 'Чат',
                            isActive: isActive,
                            onTap: () => onOpenChat(chatId),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatItem extends StatefulWidget {
  final String title;
  final bool isActive;
  final VoidCallback onTap;

  const _ChatItem({
    required this.title,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_ChatItem> createState() => _ChatItemState();
}

class _ChatItemState extends State<_ChatItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: widget.isActive
              ? const Color(0x1A7C3AED) // активный — фиолетовый фон
              : _pressed
                  ? const Color(0x1AFFFFFF)
                  : Colors.transparent,
          border: widget.isActive
              ? Border.all(color: AppTheme.purple.withOpacity(0.4), width: 0.5)
              : null,
        ),
        child: Row(
          children: [
            // Иконка чата
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: widget.isActive ? AppTheme.brandGradient : null,
                color: widget.isActive ? null : AppTheme.glassWhite,
                border: widget.isActive
                    ? null
                    : Border.all(color: AppTheme.glassBorder, width: 0.5),
              ),
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 15,
                color: widget.isActive
                    ? Colors.white
                    : AppTheme.purpleLight,
              ),
            ),
            const SizedBox(width: 10),

            // Название
            Expanded(
              child: Text(
                widget.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: widget.isActive
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: widget.isActive
                      ? AppTheme.textPrimary
                      : AppTheme.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Активная метка
            if (widget.isActive)
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.purpleLight,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

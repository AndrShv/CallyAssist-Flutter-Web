import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_panel.dart';

class ProfileMenu extends StatefulWidget {
  final String userName;
  final String? userPhotoUrl;
  final VoidCallback onClose;
  final VoidCallback onLogout;

  const ProfileMenu({
    super.key,
    required this.userName,
    required this.userPhotoUrl,
    required this.onClose,
    required this.onLogout,
  });

  @override
  State<ProfileMenu> createState() => _ProfileMenuState();
}

class _ProfileMenuState extends State<ProfileMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  // Customization state
  String _userName = '';
  String _assistantName = 'Cally';
  String _personality = '';
  int _selectedColorIdx = 0;

  final List<List<Color>> _colorOptions = [
    [const Color(0xFFA78BFA), const Color(0xFFEC4899), const Color(0xFF38BDF8)],
    [const Color(0xFF38BDF8), const Color(0xFF34D399)],
    [const Color(0xFFFB923C), const Color(0xFFF43F5E)],
    [const Color(0xFFFACC15), const Color(0xFF84CC16)],
    [const Color(0xFF818CF8), const Color(0xFF06B6D4)],
  ];

  @override
  void initState() {
    super.initState();
    _userName = widget.userName;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0.3, -0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _close() async {
    await _ctrl.reverse();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _close,
      child: Container(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Backdrop blur overlay
            Positioned.fill(
              child: FadeTransition(
                opacity: _fade,
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                ),
              ),
            ),
            // Menu card — top right
            Positioned(
              top: 60,
              right: 16,
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slide,
                  child: GestureDetector(
                    onTap: () {}, // consume taps inside menu
                    child: _buildMenuCard(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xEE0D0D1A),
        border: Border.all(color: AppTheme.glassBorderMid, width: 0.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile header
          _buildProfileHeader(),
          _divider(),
          // Settings section
          _menuItem(
            icon: Icons.settings_outlined,
            label: 'Настройки',
            onTap: () {},
          ),
          _divider(),
          // Customization section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              'КАСТОМИЗАЦИЯ',
              style: TextStyle(
                fontSize: 10,
                color: AppTheme.purple.withOpacity(0.8),
                letterSpacing: 0.8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          _buildTextField(
            label: 'Твоё имя',
            value: _userName,
            onChanged: (v) => setState(() => _userName = v),
          ),
          _buildTextField(
            label: 'Имя ассистента',
            value: _assistantName,
            onChanged: (v) => setState(() => _assistantName = v),
          ),
          // Color picker
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Цвет персонажа',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textTertiary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(_colorOptions.length, (i) {
                    final selected = _selectedColorIdx == i;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedColorIdx = i);
                        HapticFeedback.selectionClick();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 8),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _colorOptions[i],
                          ),
                          border: Border.all(
                            color: selected
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Personality
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Характер ассистента',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textTertiary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0x0FFFFFFF),
                    border: Border.all(
                      color: AppTheme.glassBorder,
                      width: 0.5,
                    ),
                  ),
                  child: TextField(
                    controller: TextEditingController(text: _personality),
                    onChanged: (v) => _personality = v,
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Например: отвечай кратко и дружелюбно...',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textHint,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Save button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                _close();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: AppTheme.brandGradient,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Сохранить',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          _divider(),
          _menuItem(
            icon: Icons.logout_rounded,
            label: 'Выйти',
            color: const Color(0xFFEC4899),
            onTap: widget.onLogout,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.brandGradient,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.userName.isNotEmpty
                  ? widget.userName[0].toUpperCase()
                  : 'A',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.userName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Text(
                'Google аккаунт',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: color ?? AppTheme.textSecondary,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: color ?? AppTheme.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textTertiary,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: const Color(0x0FFFFFFF),
              border: Border.all(color: AppTheme.glassBorder, width: 0.5),
            ),
            child: TextField(
              controller: TextEditingController(text: value)
                ..selection = TextSelection.fromPosition(
                  TextPosition(offset: value.length),
                ),
              onChanged: onChanged,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      height: 0.5,
      color: AppTheme.glassBorder,
    );
  }
}

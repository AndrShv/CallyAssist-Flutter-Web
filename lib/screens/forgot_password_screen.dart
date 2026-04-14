import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_orbs.dart';
import '../widgets/glass_button.dart';
import 'login_screen.dart';

// ─────────────────────────── Screen 1: Enter email ───────────────────────────

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this);
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Введи email');
      return;
    }

    setState(() { _isLoading = true; _error = null; });

    try {
      await ApiService.forgotPassword(email);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResetCodeScreen(email: email),
          ),
        );
      }
    } on DioException catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.response?.statusCode == 404
            ? 'Email не найден'
            : 'Ошибка отправки кода';
      });
    } catch (_) {
      setState(() { _isLoading = false; _error = 'Что-то пошло не так'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: Stack(
        children: [
          const AnimatedOrbs(),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Back
                    _BackButton(onTap: () => Navigator.pop(context)),

                    const SizedBox(height: 36),

                    // Icon
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: const Color(0x12FFFFFF),
                        border: Border.all(color: AppTheme.glassBorder),
                      ),
                      child: const Icon(Icons.lock_reset_rounded,
                          color: AppTheme.purpleLight, size: 26),
                    ),

                    const SizedBox(height: 20),

                    const Text('Забыл пароль?',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary, letterSpacing: -0.5)),

                    const SizedBox(height: 8),

                    const Text(
                      'Введи email и мы отправим\nкод для сброса пароля',
                      style: TextStyle(fontSize: 14, color: AppTheme.textTertiary,
                          height: 1.5),
                    ),

                    const SizedBox(height: 32),

                    _GlassField(
                      controller: _emailController,
                      hint: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    const SizedBox(height: 16),

                    GlassButton(
                      onTap: _isLoading ? null : _sendCode,
                      isLoading: _isLoading,
                      isPrimary: true,
                      child: const Text('Отправить код',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),

                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: _ErrorCard(message: _error!),
                      ),

                    const Spacer(),

                    // Back to login
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        ),
                        child: const Text(
                          'Вернуться к входу',
                          style: TextStyle(fontSize: 13, color: AppTheme.purpleLight,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Screen 2: Enter code + new password ───────────────────────────

class ResetCodeScreen extends StatefulWidget {
  final String email;
  const ResetCodeScreen({super.key, required this.email});

  @override
  State<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

class _ResetCodeScreenState extends State<ResetCodeScreen>
    with SingleTickerProviderStateMixin {
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;
  bool _obscure1 = true;
  bool _obscure2 = true;
  String? _error;
  String? _success;

  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this);
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    final code = _codeController.text.trim();
    final newPass = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();

    if (code.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      setState(() => _error = 'Заполни все поля');
      return;
    }

    if (newPass != confirm) {
      setState(() => _error = 'Пароли не совпадают');
      return;
    }

    if (newPass.length < 6) {
      setState(() => _error = 'Пароль должен быть минимум 6 символов');
      return;
    }

    setState(() { _isLoading = true; _error = null; });

    try {
      await ApiService.resetPassword(token: code, newPassword: newPass);

      if (mounted) {
        // Небольшая задержка чтобы показать успех
        setState(() {
          _isLoading = false;
          _success = 'Пароль успешно изменён!';
        });

        await Future.delayed(const Duration(seconds: 1500));

        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      }
    } on DioException catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.response?.statusCode == 400
            ? 'Неверный или истёкший код'
            : 'Ошибка сброса пароля';
      });
    } catch (_) {
      setState(() { _isLoading = false; _error = 'Что-то пошло не так'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDeep,
      body: Stack(
        children: [
          const AnimatedOrbs(),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    _BackButton(onTap: () => Navigator.pop(context)),

                    const SizedBox(height: 36),

                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: const Color(0x12FFFFFF),
                        border: Border.all(color: AppTheme.glassBorder),
                      ),
                      child: const Icon(Icons.mark_email_read_outlined,
                          color: AppTheme.purpleLight, size: 26),
                    ),

                    const SizedBox(height: 20),

                    const Text('Введи код',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary, letterSpacing: -0.5)),

                    const SizedBox(height: 8),

                    Text(
                      'Код отправлен на\n${widget.email}',
                      style: const TextStyle(fontSize: 14, color: AppTheme.textTertiary,
                          height: 1.5),
                    ),

                    const SizedBox(height: 32),

                    // Code field — large centered
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: const Color(0x0DFFFFFF),
                        border: Border.all(color: AppTheme.glassBorder, width: 0.5),
                      ),
                      child: TextField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                          letterSpacing: 8,
                        ),
                        decoration: const InputDecoration(
                          hintText: '000000',
                          hintStyle: TextStyle(
                            fontSize: 28, color: AppTheme.textHint, letterSpacing: 8,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 18),
                        ),
                        maxLength: 6,
                        buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _GlassField(
                      controller: _passwordController,
                      hint: 'Новый пароль',
                      icon: Icons.lock_outline_rounded,
                      obscureText: _obscure1,
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscure1 = !_obscure1),
                        icon: Icon(
                          _obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppTheme.textTertiary, size: 18,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    _GlassField(
                      controller: _confirmController,
                      hint: 'Повтори пароль',
                      icon: Icons.lock_outline_rounded,
                      obscureText: _obscure2,
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscure2 = !_obscure2),
                        icon: Icon(
                          _obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppTheme.textTertiary, size: 18,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    GlassButton(
                      onTap: _isLoading ? null : _resetPassword,
                      isLoading: _isLoading,
                      isPrimary: true,
                      child: const Text('Сохранить пароль',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _error != null
                          ? Padding(
                              key: const ValueKey('error'),
                              padding: const EdgeInsets.only(top: 14),
                              child: _ErrorCard(message: _error!),
                            )
                          : _success != null
                              ? Padding(
                                  key: const ValueKey('success'),
                                  padding: const EdgeInsets.only(top: 14),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: const Color(0x1A34D399),
                                      border: Border.all(color: const Color(0x3334D399)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle_outline_rounded,
                                            color: Color(0xFF34D399), size: 16),
                                        const SizedBox(width: 8),
                                        Text(_success!,
                                            style: const TextStyle(
                                                fontSize: 13, color: Color(0xFF34D399))),
                                      ],
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 28),

                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Text('Отправить код заново',
                            style: TextStyle(fontSize: 13, color: AppTheme.purpleLight,
                                fontWeight: FontWeight.w500)),
                      ),
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Shared widgets ───────────────────────────

class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: const Color(0x0FFFFFFF),
          border: Border.all(color: AppTheme.glassBorder),
        ),
        child: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 14, color: AppTheme.textSecondary),
      ),
    );
  }
}

class _GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffix;

  const _GlassField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0x0DFFFFFF),
        border: Border.all(color: AppTheme.glassBorder, width: 0.5),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 15, color: AppTheme.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.textHint, fontSize: 15),
          prefixIcon: Icon(icon, color: AppTheme.textTertiary, size: 18),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0x1AEC4899),
        border: Border.all(color: const Color(0x33EC4899), width: 0.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.pink, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(message,
              style: const TextStyle(fontSize: 12, color: AppTheme.pink))),
        ],
      ),
    );
  }
}

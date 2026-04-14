import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_button.dart';
import '../widgets/animated_orbs.dart';
import 'home_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _floatController;
  late Animation<double> _fadeIn;
  late Animation<double> _float;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _float = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _fadeController.forward();
    _checkExistingSession();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _floatController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkExistingSession() async {
    final token = await ApiService.getToken();
    if (token != null && mounted) {
      final name = await ApiService.getUserName() ?? '';
      _navigateToHome(name: name);
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Заполни все поля');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await ApiService.login(email: email, password: password);
      final token = data['token'] as String;
      await ApiService.saveToken(token);
      await ApiService.saveUser(data);

      if (mounted) _navigateToHome(name: data['username'] ?? '');
    } on DioException catch (e) {
      setState(() {
        _isLoading = false;
        if (e.response?.statusCode == 401) {
          _errorMessage = 'Неверный email или пароль';
        } else if (e.type == DioExceptionType.connectionTimeout) {
          _errorMessage = 'Сервер не отвечает';
        } else {
          _errorMessage = 'Ошибка: ${e.message}';
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Что-то пошло не так';
      });
    }
  }

  void _navigateToHome({required String name}) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => HomeScreen(
          userName: name,
          userPhotoUrl: null,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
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
              opacity: _fadeIn,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 48),

                    // Logo
                    AnimatedBuilder(
                      animation: _float,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, _float.value),
                        child: child,
                      ),
                      child: _buildLogo(),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Cally',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        letterSpacing: -1.0,
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Войди в свой аккаунт',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textTertiary,
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Google OAuth button
                    GlassButton(
                      onTap: _isLoading ? null : () {
                        // TODO: Google OAuth через Spring Boot
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _GoogleIcon(),
                          const SizedBox(width: 12),
                          const Text(
                            'Войти через Google',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Divider
                    Row(
                      children: [
                        Expanded(child: Container(height: 0.5, color: AppTheme.glassBorder)),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('или', style: TextStyle(fontSize: 12, color: AppTheme.textHint)),
                        ),
                        Expanded(child: Container(height: 0.5, color: AppTheme.glassBorder)),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Email field
                    _GlassTextField(
                      controller: _emailController,
                      hint: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    const SizedBox(height: 12),

                    // Password field
                    _GlassTextField(
                      controller: _passwordController,
                      hint: 'Пароль',
                      icon: Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppTheme.textTertiary,
                          size: 18,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Forgot password
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        ),
                        child: const Text(
                          'Забыл пароль?',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.purpleLight,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Login button
                    GlassButton(
                      onTap: _isLoading ? null : _handleLogin,
                      isLoading: _isLoading,
                      isPrimary: true,
                      child: const Text(
                        'Войти',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    // Error
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _errorMessage != null
                          ? Padding(
                              key: ValueKey(_errorMessage),
                              padding: const EdgeInsets.only(top: 14),
                              child: _ErrorBanner(message: _errorMessage!),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 28),

                    // Register link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Нет аккаунта? ',
                          style: TextStyle(fontSize: 13, color: AppTheme.textHint),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen()),
                          ),
                          child: const Text(
                            'Зарегистрироваться',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.purpleLight,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Продолжая, ты соглашаешься с условиями\nиспользования Cally',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: AppTheme.textHint, height: 1.6),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0x12FFFFFF),
        border: Border.all(color: AppTheme.glassBorder, width: 1),
      ),
      child: Center(
        child: CustomPaint(size: const Size(42, 42), painter: _MiniCharPainter()),
      ),
    );
  }
}

// ─────────────────────────── Register screen ───────────────────────────

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_usernameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      setState(() => _error = 'Заполни все поля');
      return;
    }

    setState(() { _isLoading = true; _error = null; });

    try {
      final data = await ApiService.register(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    } on DioException catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.response?.statusCode == 400
            ? 'Email уже зарегистрирован'
            : 'Ошибка регистрации';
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  const SizedBox(height: 40),

                  // Back button
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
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
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text('Создай аккаунт',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary, letterSpacing: -0.5)),
                  const SizedBox(height: 6),
                  const Text('Заполни данные для регистрации',
                      style: TextStyle(fontSize: 14, color: AppTheme.textTertiary)),

                  const SizedBox(height: 32),

                  _GlassTextField(
                    controller: _usernameController,
                    hint: 'Имя',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                  _GlassTextField(
                    controller: _emailController,
                    hint: 'Email',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _GlassTextField(
                    controller: _passwordController,
                    hint: 'Пароль',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscure,
                    suffix: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppTheme.textTertiary, size: 18,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  GlassButton(
                    onTap: _isLoading ? null : _handleRegister,
                    isLoading: _isLoading,
                    isPrimary: true,
                    child: const Text('Зарегистрироваться',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),

                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: _ErrorBanner(message: _error!),
                    ),

                  const SizedBox(height: 28),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Уже есть аккаунт? ',
                          style: TextStyle(fontSize: 13, color: AppTheme.textHint)),
                      GestureDetector(
                        onTap: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ),
                        child: const Text('Войти',
                            style: TextStyle(fontSize: 13, color: AppTheme.purpleLight,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Shared widgets ───────────────────────────

class _GlassTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffix;

  const _GlassTextField({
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

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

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
          Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 12, color: AppTheme.pink)),
          ),
        ],
      ),
    );
  }
}

class _GoogleIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 18, height: 18,
      child: CustomPaint(painter: _GooglePainter()),
    );
  }
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    for (final entry in [
      [const Color(0xFF4285F4), -math.pi / 2],
      [const Color(0xFF34A853), 0.0],
      [const Color(0xFFFBBC05), math.pi / 2],
      [const Color(0xFFEA4335), math.pi],
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        entry[1] as double, math.pi / 2, false,
        Paint()
          ..color = entry[0] as Color
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.22,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(c.dx, c.dy - size.height * 0.07, r * 0.9, size.height * 0.15),
      Paint()..color = const Color(0xFF4285F4),
    );
  }
  @override bool shouldRepaint(_) => false;
}

class _MiniCharPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFC4B5FD), Color(0xFFEC4899), Color(0xFF38BDF8)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    final cx = size.width / 2;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, size.height * 0.72),
          width: size.width * 0.5, height: size.height * 0.45), paint);
    canvas.drawCircle(Offset(cx, size.height * 0.38), size.width * 0.32, paint);
    final eye = Paint()..color = Colors.white.withOpacity(0.9);
    canvas.drawCircle(Offset(cx - 6, size.height * 0.37), 4, eye);
    canvas.drawCircle(Offset(cx + 6, size.height * 0.37), 4, eye);
  }
  @override bool shouldRepaint(_) => false;
}

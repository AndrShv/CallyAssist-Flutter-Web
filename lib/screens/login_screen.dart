import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_button.dart';
import '../widgets/animated_orbs.dart';
import 'home_screen.dart';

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
  bool _isLoading = false;
  String? _errorMessage;

  // ─── Конфигурация — поменяй под свои значения ───────────────────
  static const String _googleClientId = '581512564337-kgoa5d4v66bplr2v7hdm83avamcb8tps.apps.googleusercontent.com';
  static const String _redirectScheme = 'com.andrshv.cally';
  static const String _apiBaseUrl = 'http://192.168.3.86:8081/api/auth';
  // ────────────────────────────────────────────────────────────────

  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeIn = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _float = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _fadeController.forward();

    // Проверяем — вдруг JWT уже сохранён (автологин)
    _checkExistingSession();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  /// Автологин: если JWT уже есть — сразу на главный экран
  Future<void> _checkExistingSession() async {
    final jwt = await _storage.read(key: 'jwt');
    if (jwt != null && mounted) {
      final name = await _storage.read(key: 'user_name') ?? '';
      final photo = await _storage.read(key: 'user_photo');
      _navigateToHome(name: name, photo: photo);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Открываем Google OAuth в браузере
      final result = await FlutterWebAuth2.authenticate(
        url: 'https://accounts.google.com/o/oauth2/v2/auth'
            '?client_id=$_googleClientId'
            '&redirect_uri=$_redirectScheme://oauth'
            '&response_type=code'
            '&scope=openid%20email%20profile'
            '&access_type=offline'
            '&prompt=consent',
        callbackUrlScheme: _redirectScheme,
      );

      // 2. Достаём code из callback URL
      final code = Uri.parse(result).queryParameters['code'];
      if (code == null) throw Exception('Не получили code от Google');

      // 3. Отправляем code на Spring Boot
      final response = await Dio().post(
        '$_apiBaseUrl/auth/google',
        data: {'code': code},
        options: Options(
          headers: {'Content-Type': 'application/json'},
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('Ошибка сервера: ${response.statusCode}');
      }

      // 4. Сохраняем JWT и данные пользователя
      final jwt = response.data['token'] as String;
      final user = response.data['user'] as Map<String, dynamic>;
      final userName = user['name'] as String? ?? '';
      final userPhoto = user['photo'] as String?;

      await Future.wait([
        _storage.write(key: 'jwt', value: jwt),
        _storage.write(key: 'user_name', value: userName),
        if (userPhoto != null)
          _storage.write(key: 'user_photo', value: userPhoto),
      ]);

      // 5. Переходим на главный экран
      if (mounted) {
        _navigateToHome(name: userName, photo: userPhoto);
      }
    } on DioException catch (e) {
      setState(() {
        _isLoading = false;
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          _errorMessage = 'Сервер не отвечает. Проверь подключение.';
        } else if (e.response?.statusCode == 401) {
          _errorMessage = 'Ошибка авторизации. Попробуй ещё раз.';
        } else {
          _errorMessage = 'Ошибка: ${e.message}';
        }
      });
    } catch (e) {
      // Если юзер просто закрыл браузер — не показываем ошибку
      final msg = e.toString();
      if (msg.contains('canceled') || msg.contains('UserCanceled')) {
        setState(() => _isLoading = false);
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = 'Что-то пошло не так. Попробуй ещё раз.';
      });
    }
  }

  void _navigateToHome({required String name, String? photo}) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => HomeScreen(
          userName: name,
          userPhotoUrl: photo,
        ),
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(opacity: anim, child: child);
        },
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
          // Background orbs
          const AnimatedOrbs(),

          // Content
          SafeArea(
            child: FadeTransition(
              opacity: _fadeIn,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),

                    // Logo + floating character
                    AnimatedBuilder(
                      animation: _float,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, _float.value),
                          child: child,
                        );
                      },
                      child: _buildLogo(),
                    ),

                    const SizedBox(height: 24),

                    // Title
                    const Text(
                      'Cally',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        letterSpacing: -1.0,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Твой голосовой ассистент.\nВойди, чтобы начать.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppTheme.textTertiary,
                        height: 1.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),

                    const Spacer(flex: 2),

                    // Google sign in
                    GlassButton(
                      onTap: _isLoading ? null : _handleGoogleSignIn,
                      isLoading: _isLoading,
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

                    const SizedBox(height: 12),

                    // Divider
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 0.5,
                            color: AppTheme.glassBorder,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'или',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textHint,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 0.5,
                            color: AppTheme.glassBorder,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Apple sign in
                    GlassButton(
                      onTap: () {},
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.apple,
                            color: AppTheme.textPrimary,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Войти через Apple',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Error message
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _errorMessage != null
                          ? Padding(
                              key: ValueKey(_errorMessage),
                              padding: const EdgeInsets.only(top: 16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: const Color(0x1AEC4899),
                                  border: Border.all(
                                    color: const Color(0x33EC4899),
                                    width: 0.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: AppTheme.pink,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.pink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const Spacer(),

                    // Terms
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Продолжая, ты соглашаешься с условиями\nиспользования Cally',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textHint,
                          height: 1.6,
                        ),
                      ),
                    ),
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
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x1AFFFFFF),
            Color(0x0AFFFFFF),
          ],
        ),
        border: Border.all(
          color: AppTheme.glassBorder,
          width: 1,
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(46, 46),
          painter: _MiniCharacterPainter(),
        ),
      ),
    );
  }
}

// ─────────────────────────── Google icon ───────────────────────────

class _GoogleIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paintRed = Paint()..color = const Color(0xFFEA4335);
    final paintBlue = Paint()..color = const Color(0xFF4285F4);
    final paintYellow = Paint()..color = const Color(0xFFFBBC05);
    final paintGreen = Paint()..color = const Color(0xFF34A853);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi / 2,
      false,
      paintBlue..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi / 2,
      false,
      paintGreen..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi / 2,
      math.pi / 2,
      false,
      paintYellow..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi / 2,
      false,
      paintRed..style = PaintingStyle.stroke..strokeWidth = size.width * 0.22,
    );

    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - size.height * 0.07,
        radius * 0.9,
        size.height * 0.15,
      ),
      paintBlue..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────── Mini character in logo ───────────────────────────

class _MiniCharacterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.35, 0.65, 1.0],
      colors: AppTheme.characterGradient,
    );

    final paint = Paint()
      ..shader =
          gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final cx = size.width / 2;

    // Body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.72),
        width: size.width * 0.5,
        height: size.height * 0.45,
      ),
      paint,
    );

    // Head
    canvas.drawCircle(
      Offset(cx, size.height * 0.38),
      size.width * 0.32,
      paint,
    );

    // Eyes white
    final eyePaint = Paint()..color = Colors.white.withOpacity(0.9);
    canvas.drawCircle(Offset(cx - 6, size.height * 0.37), 4, eyePaint);
    canvas.drawCircle(Offset(cx + 6, size.height * 0.37), 4, eyePaint);

    // Pupils
    final pupilPaint = Paint()..color = const Color(0xFF1E0A3C);
    canvas.drawCircle(Offset(cx - 5.5, size.height * 0.37), 2, pupilPaint);
    canvas.drawCircle(Offset(cx + 6.5, size.height * 0.37), 2, pupilPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

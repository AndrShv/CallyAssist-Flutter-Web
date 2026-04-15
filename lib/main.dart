import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:app_links/app_links.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

// Импорты твоих файлов
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await const FlutterSecureStorage().deleteAll();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const CallyApp());
}

class CallyApp extends StatefulWidget {
  const CallyApp({super.key});

  @override
  State<CallyApp> createState() => _CallyAppState();
}

class _CallyAppState extends State<CallyApp> {
  late AppLinks _appLinks;
  // 1. Создаем глобальный ключ для навигации
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    _appLinks = AppLinks();
    _appLinks.uriLinkStream.listen((uri) {
      debugPrint("🔗 Пришел Deep Link: $uri");
      _handleDeepLink(uri);
    });
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme == 'com.andrshv.cally') {
      final token = uri.queryParameters['token'];

      if (token != null) {
        try {
          Map<String, dynamic> decodedToken = JwtDecoder.decode(token);
          String userEmail = decodedToken['sub'] ?? 'User';

          debugPrint("✅ Токен декодирован, перехожу на Home...");

          // 2. Используем ключ вместо контекста для навигации
          _navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => HomeScreen(userName: userEmail),
            ),
                (route) => false,
          );
        } catch (e) {
          debugPrint("❌ Ошибка декодирования токена: $e");
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // 3. ПРИВЯЗЫВАЕМ КЛЮЧ ТУТ
      navigatorKey: _navigatorKey,
      title: 'Cally',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const LoginScreen(),
    );
  }
}
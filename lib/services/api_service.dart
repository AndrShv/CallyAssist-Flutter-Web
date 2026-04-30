import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  //для локального тестирования
  //static const String baseUrl = 'http://192.168.3.86:8081';
  //static const String chatBaseUrl = 'http://192.168.3.86:8082';

  static const String baseUrl = 'https://knox-exopoditic-azalea.ngrok-free.dev';
  static const String chatBaseUrl = 'https://knox-exopoditic-azalea.ngrok-free.dev';

  static const _storage = FlutterSecureStorage();

  // ── MAIN (AUTH) ──────────────────────────────────────────────
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    },
  ))
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['ngrok-skip-browser-warning'] = 'true';

          final token = await _storage.read(key: 'jwt');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
      ),
    );

  // ── CHAT DIO (8082) ──────────────────────────────────────────
  static final Dio _chatDio = Dio(BaseOptions(
    baseUrl: chatBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    },
  ))
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['ngrok-skip-browser-warning'] = 'true';

          final token = await _storage.read(key: 'jwt');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
      ),
    );

  // ── AUTH ──────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final r = await _dio.post('/api/auth/register', data: {
      'username': username,
      'email': email,
      'password': password,
      'role': 'USER',
    });
    return r.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final r = await _dio.post('/api/auth/login', data: {
      'email': email,
      'password': password,
    });
    return r.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final r = await _dio.get('/api/auth/me');
    return r.data as Map<String, dynamic>;
  }

  // ── PASSWORD RESET ────────────────────────────────────────────

  static Future<void> forgotPassword(String email) async {
    await _dio.post('/api/password/reset/request', data: {'email': email});
  }

  static Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _dio.post('/api/password/reset/confirm', data: {
      'token': token,
      'newPassword': newPassword,
    });
  }

  // ── CHATS (8082) ─────────────────────────────────────────────

  static Future<List<dynamic>> getAllChats(String userId) async {
    if (userId.isEmpty) {
      throw Exception("userId is empty");
    }

    final r = await _chatDio.get('/api/chat/user/$userId/all');
    return r.data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createChat({
    required String title,
    required String circumstances,
    required String userId,
  }) async {
    final r = await _chatDio.post('/api/chat', data: {
      'title': title,
      'userId': userId,
      'circumstances': circumstances,
    });
    return r.data as Map<String, dynamic>;
  }

  static Future<void> deleteChat(String chatId) async {
    await _chatDio.delete('/api/chat/$chatId');
  }

  static Future<Map<String, dynamic>> archiveChat(String chatId) async {
    final r = await _chatDio.patch('/api/chat/$chatId/archive');
    return r.data as Map<String, dynamic>;
  }

  // ── MESSAGES (8082) ──────────────────────────────────────────

  static Future<List<dynamic>> getMessages(String chatId) async {
    try {
      final r = await _chatDio.get('/api/chat-message/chat/$chatId');
      return r.data as List<dynamic>;
    } catch (e) {
      print("❌ GET MESSAGES ERROR: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> sendMessage({
    required String chatId,
    required String message,
  }) async {
    try {
      print("➡️ API CALL: /api/chat-message/send | ChatId: $chatId");

      final r = await _chatDio.post('/api/chat-message/send', data: {
        'chatId': chatId,
        'message': message,
      });

      print("✅ API RESPONSE SUCCESS: ${r.data}");
      return r.data as Map<String, dynamic>;
    } catch (e) {
      print("❌ API SEND MESSAGE ERROR: $e");
      rethrow;
    }
  }

  // ── STORAGE ───────────────────────────────────────────────────

  static Future<void> saveToken(String token) async {
    await _storage.write(key: 'jwt', value: token);
  }

  static Future<void> saveUser(Map<String, dynamic> user) async {
    if (user['id'] == null) {
      throw Exception("User ID is null — backend bug");
    }

    await _storage.write(key: 'user_id', value: user['id'].toString());
    await _storage.write(key: 'user_name', value: user['username'] ?? '');
    await _storage.write(key: 'user_email', value: user['email'] ?? '');
  }

  static Future<String?> getToken() => _storage.read(key: 'jwt');

  static Future<String?> getUserId() async {
    final id = await _storage.read(key: 'user_id');

    print("🔥 USER_ID FROM STORAGE: $id");

    if (id == null || id.isEmpty || id == 'all') {
      return null;
    }

    return id;
  }
  static Future<String?> getUserName() => _storage.read(key: 'user_name');

  static Future<void> logout() async {
    try {
      print("Storage: Начало очистки...");
      await _storage.deleteAll();
      print("Storage: Очищено успешно");
    } catch (e) {
      print("Storage Error: $e");
      await _storage.delete(key: 'jwt');
    }
  }
}

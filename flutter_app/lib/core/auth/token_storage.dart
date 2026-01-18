import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  final FlutterSecureStorage _s;

  const TokenStorage([FlutterSecureStorage? storage])
      : _s = storage ?? const FlutterSecureStorage();

  Future<String?> getAccessToken() => _s.read(key: 'accessToken');
  Future<String?> getRefreshToken() => _s.read(key: 'refreshToken');
  Future<String?> getRole() => _s.read(key: 'role');

  Future<void> setTokens({required String accessToken, required String refreshToken}) async {
    await _s.write(key: 'accessToken', value: accessToken);
    await _s.write(key: 'refreshToken', value: refreshToken);
  }

  Future<void> setRole(String role) => _s.write(key: 'role', value: role);

  Future<void> clear() async {
    await _s.delete(key: 'accessToken');
    await _s.delete(key: 'refreshToken');
    await _s.delete(key: 'role');
  }
}

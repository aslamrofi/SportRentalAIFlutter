import 'package:shared_preferences/shared_preferences.dart';

/// Passwordless local username persistence matching `SportRentalPrefs`.
class AuthService {
  static const String _usernameKey = 'username';

  Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_usernameKey);
    if (value == null || value.trim().isEmpty) return null;
    return value;
  }

  Future<String> login(String rawUsername) async {
    final cleanUsername = rawUsername.trim().replaceAll(' ', '').toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, cleanUsername);
    return cleanUsername;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static String formatDisplayName(String username) {
    if (username.isEmpty) return 'User';
    return username[0].toUpperCase() + username.substring(1);
  }

  static String formatEmail(String username) => '$username@sportrental.com';
}

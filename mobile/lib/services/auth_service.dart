import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _nicknameKey = 'user_nickname';
  static const String _emailKey = 'user_email';
  static const String _isRegisteredKey = 'is_registered';
  static const String _mapLatKey = 'map_center_lat';
  static const String _mapLngKey = 'map_center_lng';
  static const String _mapZoomKey = 'map_zoom';

  // Register a new user
  static Future<bool> register({
    required String nickname,
    required String email,
    required String password,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nicknameKey, nickname);
      await prefs.setString(_emailKey, email);
      await prefs.setBool(_isRegisteredKey, true);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Check if user is registered
  static Future<bool> isRegistered() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_isRegisteredKey) ?? false;
    } catch (e) {
      return false;
    }
  }

  // Get user nickname
  static Future<String?> getNickname() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_nicknameKey);
    } catch (e) {
      return null;
    }
  }

  // Get user email
  static Future<String?> getEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_emailKey);
    } catch (e) {
      return null;
    }
  }

  // Logout user
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_nicknameKey);
      await prefs.remove(_emailKey);
      await prefs.setBool(_isRegisteredKey, false);
    } catch (e) {
      // Handle error silently
    }
  }

  // Save nickname for sharing
  static Future<bool> saveNickname(String nickname) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_nicknameKey, nickname);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Save share location toggle state
  static Future<bool> saveShareLocation(bool shareLocation) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('share_location', shareLocation);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Get share location toggle state
  static Future<bool> getShareLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('share_location') ?? false;
    } catch (e) {
      return false;
    }
  }

  // Save map position (center + zoom)
  static Future<void> saveMapPosition(
    double latitude,
    double longitude,
    double zoom,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_mapLatKey, latitude);
      await prefs.setDouble(_mapLngKey, longitude);
      await prefs.setDouble(_mapZoomKey, zoom);
    } catch (e) {
      // ignore errors silently
    }
  }

  // Get last saved map position
  static Future<Map<String, double>?> getMapPosition() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble(_mapLatKey);
      final lng = prefs.getDouble(_mapLngKey);
      final zoom = prefs.getDouble(_mapZoomKey);
      if (lat == null || lng == null || zoom == null) {
        return null;
      }
      return {
        'latitude': lat,
        'longitude': lng,
        'zoom': zoom,
      };
    } catch (e) {
      return null;
    }
  }
}


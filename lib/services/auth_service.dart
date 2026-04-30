import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// AuthService handles local authentication, token storage, and fingerprint login
class AuthService {
  static final LocalAuthentication _localAuth = LocalAuthentication();
  
  // ==================== TOKEN MANAGEMENT ====================
  
  /// Save auth token and user data after successful login
  static Future<void> saveAuthData(String token, dynamic user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    // Handle both Map and User object
    if (user is Map<String, dynamic>) {
      await prefs.setString('user_data', json.encode(user));
    } else if (user != null) {
      await prefs.setString('user_data', json.encode(user));
    }
    await prefs.setBool('is_logged_in', true);
  }
  
  /// Get stored auth token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }
  
  /// Get stored user data
  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('user_data');
    if (userJson != null) {
      return json.decode(userJson);
    }
    return null;
  }

  /// Get current logged-in username
  static Future<String?> getCurrentUsername() async {
    final userData = await getUserData();
    return userData?['username']?.toString();
  }
  
  /// Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }
  
  /// Clear all auth data (logout)
  static Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
    await prefs.remove('is_logged_in');
    await prefs.remove('fingerprint_enabled');
    await prefs.remove('saved_username');
  }
  
  // ==================== FINGERPRINT MANAGEMENT ====================
  
  /// Save fingerprint preference and username for quick login
  static Future<void> saveFingerprintPreference(bool enabled, String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('fingerprint_enabled', enabled);
    await prefs.setString('saved_username', username);
  }
  
  /// Check if fingerprint login is enabled
  static Future<bool> isFingerprintEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('fingerprint_enabled') ?? false;
  }
  
  /// Get saved username for fingerprint login
  static Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('saved_username');
  }
  
  /// Check if device supports biometric authentication
  static Future<bool> isDeviceSupported() async {
    if (kIsWeb) return false;
    try {
      return await _localAuth.isDeviceSupported();
    } catch (e) {
      print('Biometric support check error: $e');
      return false;
    }
  }
  
  /// Check if biometrics are available on the device
  static Future<bool> canCheckBiometrics() async {
    if (kIsWeb) return false;
    try {
      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } catch (e) {
      print('Biometric availability check error: $e');
      return false;
    }
  }
  
  /// Authenticate using biometrics (fingerprint/face)
  static Future<bool> authenticateWithBiometrics({String localizedReason = 'Authenticate to login'}) async {
    if (kIsWeb) return false;
    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );
      return didAuthenticate;
    } catch (e) {
      print('Biometric authentication error: $e');
      return false;
    }
  }
  
  // ==================== LOGIN FLOW ====================
  
  /// Perform full login with username/password and save data
  static Future<Map<String, dynamic>> login(String username, String password, {bool enableFingerprint = false}) async {
    try {
      final result = await ApiService.login(username, password);
      
      if (result['success'] == true) {
        try {
          await saveAuthData(result['token'], result['user']);
        } catch (e) {
          print('⚠️ Failed to save auth data: $e');
          // Continue even if local save fails - at least API login succeeded
        }
        
        if (enableFingerprint) {
          try {
            await saveFingerprintPreference(true, username);
          } catch (e) {
            print('⚠️ Failed to save fingerprint pref: $e');
          }
        }
      }
      
      return result;
    } catch (e) {
      print('❌ AuthService.login exception: $e');
      return {
        'success': false,
        'message': 'Login error: $e',
      };
    }
  }
  
  /// Perform fingerprint login
  static Future<Map<String, dynamic>> loginWithFingerprint() async {
    final didAuthenticate = await authenticateWithBiometrics(
      localizedReason: 'Place your finger on the sensor to login',
    );
    
    if (!didAuthenticate) {
      return {
        'success': false,
        'message': 'Fingerprint authentication failed or cancelled',
      };
    }
    
    final savedUsername = await getSavedUsername();
    if (savedUsername == null || savedUsername.isEmpty) {
      return {
        'success': false,
        'message': 'No saved username found. Please login with password first.',
      };
    }
    
    return {
      'success': true,
      'message': 'Fingerprint verified. Please enter your password.',
      'username': savedUsername,
      'requiresPassword': true,
    };
  }
  
  // ==================== AUTO LOGIN ====================
  
  /// Check if we can auto-login (token exists and is valid)
  static Future<bool> canAutoLogin() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}

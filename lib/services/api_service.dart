import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/user.dart';
import 'auth_service.dart';

class ApiService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:5272';
    }
    try {
      return Platform.isAndroid ? 'http://10.0.2.2:5272' : 'http://192.168.137.1:5272';
    } catch (e) {
      return 'http://10.0.2.2:5272';
    }
  }
  
  static Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      print('Attempting login to: $baseUrl/api/auth/login');
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'token': data['token'],
          'user': User.fromJson(data['user']),
          'message': 'Login successful',
        };
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Login failed',
        };
      }
    } catch (e) {
      print('Login error: $e');
      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }

  // All other methods implemented based on calls...
  static Future<List<dynamic>> getStores() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/auth/stores'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Get stores error: $e');
      return [];
    }
  }

  static Future<List<dynamic>> searchStores(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/stores/search?query=${Uri.encodeComponent(query)}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Search stores error: $e');
      return [];
    }
  }

  static Future<List<dynamic>> searchItems(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/items/search?query=${Uri.encodeComponent(query)}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Search items error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getStoreCounts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/stores/counts'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Get store counts error: $e');
      return null;
    }
  }

  static Future<List<dynamic>> getUsers() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/users'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Get users error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> lookupItemByBarcode(String barcode) async {
    try {
      final encodedBarcode = Uri.encodeComponent(barcode);
      final response = await http.get(
        Uri.parse('$baseUrl/api/items/lookup/$encodedBarcode'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Lookup error: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> addCount(Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/count/add'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        return {'success': true, 'message': result['message'] ?? 'Added'};
      }
      return {'success': false, 'message': 'Failed to add count'};
    } catch (e) {
      print('Add count error: $e');
      return {'success': false, 'message': 'Connection error'};
    }
  }

  static Future<List<dynamic>?> getCountSession(String storeCode, String rack) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/count/session?storeCode=${Uri.encodeComponent(storeCode)}&rack=${Uri.encodeComponent(rack)}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Get session error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> postCounts(String storeCode, String rack) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/count/post'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'storeCode': storeCode, 'rack': rack}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {'success': true, 'message': data['message'] ?? 'Posted'};
      }
      return {'success': false, 'message': 'Failed to post'};
    } catch (e) {
      print('Post counts error: $e');
      return {'success': false, 'message': 'Connection error'};
    }
  }

  static Future<List<dynamic>?> getCountResults({String? storeCode, String? rack}) async {
    try {
      var url = '$baseUrl/api/count/results';
      if (storeCode != null && storeCode.isNotEmpty) {
        url += '?storeCode=${Uri.encodeComponent(storeCode)}';
      }
      if (rack != null && rack.isNotEmpty) {
        url += '${storeCode != null && storeCode.isNotEmpty ? '&' : '?'}rack=${Uri.encodeComponent(rack)}';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Get count results error: $e');
      return [];
    }
  }

  static Future<List<String>> getPostedStores() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/count/stores/posted'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<String>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Get posted stores error: $e');
      return [];
    }
  }

  static Future<bool> deleteCount(int countId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/count/$countId'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('Delete count error: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> updateCount(int countId, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/count/$countId'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        return {'success': true, 'message': result['message'] ?? 'Updated'};
      }
      return {'success': false, 'message': 'Update failed'};
    } catch (e) {
      print('Update count error: $e');
      return {'success': false, 'message': 'Connection error'};
    }
  }

  static Future<Map<String, dynamic>> logout() async {
    try {
      final token = await AuthService.getToken();
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/logout'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Logged out',
        };
      }
      return {'success': true, 'message': 'Logged out locally'};
    } catch (e) {
      print('Logout error: $e');
      return {'success': true, 'message': 'Logged out locally'};
    }
  }

  static Future<List<dynamic>?> getStoresForExport() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/download-stores'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Get stores for export error: $e');
      return null;
    }
  }

  static Future<List<dynamic>?> getItemsForExport() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/download-items'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return List<dynamic>.from(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Get items for export error: $e');
      return null;
    }
  }

  static Future<bool> uploadStores(List<Map<String, dynamic>> stores) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/upload-stores'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(stores),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Upload stores error: $e');
      return false;
    }
  }

  static Future<bool> uploadItems(List<Map<String, dynamic>> items) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/upload-items'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(items),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Upload items error: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> syncData() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/admin/sync'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'stores': data['stores'],
          'items': data['items'],
        };
      }
      return null;
    } catch (e) {
      print('Sync error: $e');
      return null;
    }
  }

  // Register method
  static Future<Map<String, dynamic>> register(User user) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(user.toJson()),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Registration successful',
          'user': User.fromJson(data['user']),
        };
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Registration failed',
        };
      }
    } catch (e) {
      print('Registration error: $e');
      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }

  // Forgot password methods
  static Future<Map<String, dynamic>> forgotPassword(String usernameOrEmail) async {
    try {
      final body = <String, String>{};
      if (usernameOrEmail.contains('@')) {
        body['email'] = usernameOrEmail;
      } else {
        body['username'] = usernameOrEmail;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Reset instructions sent.',
          'token': data['token'],
        };
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to send reset request',
        };
      }
    } catch (e) {
      print('Forgot password error: $e');
      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }

  static Future<Map<String, dynamic>> resetPassword(String token, String newPassword) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'token': token,
          'newPassword': newPassword,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset successful',
        };
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to reset password',
        };
      }
    } catch (e) {
      print('Reset password error: $e');
      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }
}


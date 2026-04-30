import 'package:flutter/foundation.dart';

class AppLogger {
  static const String _tag = '[DENIMHUB]';

  static void d(String message) {
    if (kDebugMode) {
      debugPrint('$_tag $message');
    }
  }

  static void e(String message) {
    debugPrint('$_tag ERROR: $message');
  }

  static void i(String message) {
    if (kDebugMode) {
      debugPrint('$_tag INFO: $message');
    }
  }
}

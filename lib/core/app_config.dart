import 'package:flutter/foundation.dart';

/// Hai chế độ build từ cùng một codebase.
///
/// Truyền lúc build/run bằng --dart-define=FLAVOR=personal|store
enum AppMode { personal, store }

class AppConfig {
  const AppConfig._();

  static const String appName = 'MS MP3';

  /// Giá trị được nhúng lúc biên dịch. Không đọc ở runtime.
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'personal',
  );

  static AppMode get mode =>
      flavor == 'store' ? AppMode.store : AppMode.personal;

  static bool get isPersonal => mode == AppMode.personal;

  /// Chỉ bản cá nhân mới có nút dán link mạng xã hội.
  static bool get allowLinkImport => isPersonal;

  static String get modeLabel => isPersonal ? 'Cá nhân' : 'Store';

  static String get defaultApiBaseUrl {
    if (kIsWeb) return 'http://localhost:8000';
    switch (defaultTargetPlatform) {
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:8000';
      case TargetPlatform.android:
      default:
        // Android emulator. Với máy thật, đổi thành IP LAN của máy chạy server.
        return 'http://10.0.2.2:8000';
    }
  }
}

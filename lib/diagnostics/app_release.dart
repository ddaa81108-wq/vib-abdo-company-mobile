import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android package metadata, not a hardcoded release number or a network call.
class AppRelease {
  const AppRelease(this.version, this.build);
  final String? version;
  final String? build;
  static AppRelease current = const AppRelease(null, null);
  String get label => version == null ? 'غير متاح' : '$version+$build';
  String? get header => version == null ? null : 'android:$version+$build';

  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final data = await const MethodChannel('app/build_info')
          .invokeMapMethod<String, Object?>('read')
          .timeout(const Duration(seconds: 2));
      final version = data?['version']?.toString();
      final build = data?['build']?.toString();
      if (version != null &&
          build != null &&
          RegExp(r'^[a-zA-Z0-9._-]{1,40}$').hasMatch(version) &&
          RegExp(r'^\d{1,12}$').hasMatch(build)) {
        current = AppRelease(version, build);
      }
    } catch (_) {
      // Unsupported previews/platforms stay explicitly unknown, never block login.
    }
  }
}

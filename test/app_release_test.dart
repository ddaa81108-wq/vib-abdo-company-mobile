import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_api_layer/api_layer.dart';
import 'package:flutter_api_layer/core/network/dio_api_client.dart';
import 'package:vib_abdo_company_mobile/diagnostics/app_release.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app/build_info');
  setUp(() {
    AppRelease.current = const AppRelease(null, null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppRelease.current = const AppRelease(null, null);
  });
  test(
    'package release is reported exactly; absent metadata stays unknown',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => {'version': '1.0.0', 'build': '28'},
          );
      await AppRelease.initialize();
      expect(AppRelease.current.label, '1.0.0+28');
      final config = ApiConfig.fromDefines(
        useFakeApi: false,
        apiBase: 'https://staging.invalid',
        clientBuild: AppRelease.current.header,
      );
      expect(
        DioApiClient.baseOptions(config).headers['X-Client-Build'],
        'android:1.0.0+28',
      );
      expect(
        DioApiClient.baseOptions(
          const ApiConfig(baseUrl: 'https://staging.invalid'),
        ).headers.containsKey('X-Client-Build'),
        false,
      );
    },
  );
  test(
    'missing platform channel never blocks login or invents a release',
    () async {
      await AppRelease.initialize();
      expect(AppRelease.current.header, isNull);
      expect(AppRelease.current.label, 'غير متاح');
    },
  );
  test('health accepts actual numeric versions and missing or malformed build fields', () {
    final health = ServerHealth.fromData({
      'status': 'ready',
      'apiVersion': 1,
      'schemaVersion': 61,
      'uiVersion': '0.15.0',
      'build': {'commit': 'abcdef1234'},
    });
    expect(health.apiVersion, '1');
    expect(health.schemaVersion, '61');
    expect(health.commit, 'abcdef1234');
    expect(
      ServerHealth.fromData({
        'build': {'commit': 10},
      }).commit,
      isNull,
    );
  });
}

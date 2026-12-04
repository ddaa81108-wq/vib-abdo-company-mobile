import 'package:flutter/material.dart';
import 'package:flutter_api_layer/api_layer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vib_abdo_company_mobile/api/api_providers.dart';
import 'package:vib_abdo_company_mobile/diagnostics/app_release.dart';
import 'package:vib_abdo_company_mobile/diagnostics/release_tile.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'release dialog remains legible on a small phone with large text, dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(() {
          tester.platformDispatcher.textScaleFactorTestValue = 1;
          AppRelease.current = const AppRelease(null, null);
        });
        AppRelease.current = const AppRelease('1.0.0', '28');
        final layer = ApiLayer.create(
          config: const ApiConfig(
            baseUrl: 'https://fake.invalid',
            useFakeApi: true,
          ),
          fakeLatency: Duration.zero,
        );
        addTearDown(layer.dispose);
        await tester.runAsync(
          () => layer.session.login(
            username: 'admin.demo',
            password: 'demo-only',
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [apiLayerProvider.overrideWithValue(layer)],
            child: MaterialApp(
              theme: dark ? ThemeData.dark() : ThemeData.light(),
              home: const Scaffold(
                body: Directionality(
                  textDirection: TextDirection.rtl,
                  child: ReleaseTile(),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('release-info')));
        await tester.pumpAndSettle();
        expect(find.text('معلومات الإصدار'), findsOneWidget);
        expect(find.textContaining('التطبيق: 1.0.0+28'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('إغلاق'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
      },
    );
  }
}

import 'dart:async';

import 'package:flutter_api_layer/api_layer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vib_abdo_company_mobile/notifications/notification_signal_bridge.dart';

const signal = RealtimeSignal(sequence: 1, topic: 'customer.changed');

void main() {
  testWidgets(
    'continuous committed signals cannot postpone notification refresh',
    (tester) async {
      var calls = 0;
      final bridge = NotificationSignalBridge(
        refresh: () async {
          calls++;
        },
      );
      addTearDown(bridge.reset);
      bridge.onSignal(RealtimeSignal.resync);
      for (var i = 0; i < 10; i++) {
        bridge.onSignal(signal);
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(calls, greaterThanOrEqualTo(4));
      expect(calls, lessThanOrEqualTo(5));
    },
  );

  testWidgets(
    'refreshes never overlap and signals during a read produce one trailing refresh',
    (tester) async {
      final held = Completer<void>();
      var calls = 0;
      final bridge = NotificationSignalBridge(
        refresh: () {
          calls++;
          return calls == 1 ? held.future : Future.value();
        },
      );
      addTearDown(bridge.reset);
      bridge.onSignal(signal);
      await tester.pump(const Duration(milliseconds: 16));
      for (var i = 0; i < 20; i++) {
        bridge.onSignal(signal);
      }
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 1);
      held.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(calls, 2);
      bridge.onSignal(signal);
      bridge.reset();
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 2);
    },
  );
}

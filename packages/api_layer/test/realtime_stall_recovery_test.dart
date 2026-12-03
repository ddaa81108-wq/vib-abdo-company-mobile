import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_api_layer/core/realtime/realtime_service.dart';
import 'package:flutter_api_layer/core/realtime/sse_realtime_service.dart';
import 'package:flutter_test/flutter_test.dart';

class StreamAdapter implements HttpClientAdapter {
  final streams = <StreamController<Uint8List>>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final stream = StreamController<Uint8List>();
    streams.add(stream);
    return ResponseBody(stream.stream, 200, headers: {
      Headers.contentTypeHeader: ['text/event-stream']
    });
  }

  @override
  void close({bool force = false}) {}
}

Future<void> until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Realtime condition timed out');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  test(
      'silent open SSE disconnects so fallback can run; heartbeat comments keep it alive',
      () async {
    final adapter = StreamAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'))
      ..httpClientAdapter = adapter;
    final service = SseRealtimeService(
        dio: dio,
        cursor: SequenceCursor(),
        idleTimeout: const Duration(milliseconds: 100));
    addTearDown(service.dispose);
    final connected = <bool>[];
    final signals = <RealtimeSignal>[];
    final changes = service.signals.listen(signals.add);
    addTearDown(changes.cancel);
    final sub = service.connection.listen(connected.add);
    addTearDown(sub.cancel);
    await service.start();
    await until(() => service.isConnected);
    for (var i = 0; i < 5; i++) {
      adapter.streams.first
          .add(Uint8List.fromList(utf8.encode(': keepalive\n\n')));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(service.isConnected, isTrue);
    }
    expect(signals.where((signal) => signal.fullResync).length, 1,
        reason: 'Heartbeat comments must never refetch all account sections');
    await until(() => connected.contains(false));
    expect(service.isConnected, isFalse);
    // The resilient transport already starts fallback polling on false.
    expect(connected, [true, false]);
  });

  test(
      'stop/start never allows the old SSE loop to reconnect or emit into the new session',
      () async {
    final adapter = StreamAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://test.invalid'))
      ..httpClientAdapter = adapter;
    final cursor = SequenceCursor();
    final service = SseRealtimeService(dio: dio, cursor: cursor);
    addTearDown(service.dispose);
    await service.start();
    await until(() => service.isConnected);
    await service.stop();
    await service.start();
    await until(() => adapter.streams.length == 2 && service.isConnected);
    adapter.streams[0].add(Uint8List.fromList(
        utf8.encode('id: 999\nevent: customer.changed\ndata: {}\n\n')));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(cursor.value, 0);
    expect(service.isConnected, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    expect(adapter.streams.length, 2);
    expect(service.isConnected, isTrue);
  });
}

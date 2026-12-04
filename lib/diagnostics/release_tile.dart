import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_api_layer/api_layer.dart';

import '../api/api_providers.dart';
import 'app_release.dart';

/// One on-demand read. No polling, credentials, financial requests or background work.
class ReleaseTile extends ConsumerWidget {
  const ReleaseTile({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: ListTile(
      key: const Key('release-info'),
      leading: const Icon(Icons.info_outline),
      title: const Text('إصدار التطبيق والاتصال'),
      subtitle: Text(
        AppRelease.current.label,
        textDirection: TextDirection.ltr,
      ),
      onTap: () {
        final watch = Stopwatch()..start();
        final check = ref
            .read(apiLayerProvider)
            .directory
            .health()
            .then<ServerHealth?>(
              (value) => value,
              onError: (Object error, StackTrace stack) => null,
            )
            .whenComplete(watch.stop);
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('معلومات الإصدار'),
            content: SingleChildScrollView(
              child: FutureBuilder<ServerHealth?>(
                future: check,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 70,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  watch.stop();
                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Text(
                      'تعذر تأكيد الاتصال بالخادم. لم تُرسل أي معاملة مالية.',
                    );
                  }
                  final health = snapshot.data!;
                  final commit = health.commit;
                  return Text(
                    'التطبيق: ${AppRelease.current.label}\nالخادم: ${health.uiVersion ?? 'غير متاح'}\nالإصدار: ${commit == null ? 'غير مُبلّغ' : commit.substring(0, commit.length < 12 ? commit.length : 12)}\nمدة فحص الاتصال: ${watch.elapsedMilliseconds} مللي ثانية\nالحالة: ${health.status == 'ready' ? 'جاهز' : 'تحتاج مراجعة'}',
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

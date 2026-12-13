import 'dart:convert';
import 'dart:io';

void main() {
  const package = 'com.vip2100.vib';
  final encoded = (Platform.environment['GOOGLE_SERVICES_JSON_BASE64'] ?? '')
      .replaceAll(RegExp(r'\s'), '');
  if (encoded.isEmpty) {
    stdout.writeln(
      'GOOGLE_SERVICES_JSON_BASE64 is not set. Firebase config will not be included.',
    );
    return;
  }

  Directory? staging;
  try {
    final bytes = base64Decode(encoded);
    final config = jsonDecode(utf8.decode(bytes));
    if (config is! Map ||
        config['project_info'] is! Map ||
        config['client'] is! List) {
      throw const FormatException();
    }
    final names = <String>[];
    for (final client in config['client'] as List) {
      final info = client is Map ? client['client_info'] : null;
      final android = info is Map ? info['android_client_info'] : null;
      final name = android is Map ? android['package_name'] : null;
      if (name is String && RegExp(r'^[A-Za-z0-9_.]+$').hasMatch(name))
        names.add(name);
    }
    if (!names.contains(package)) {
      stderr.writeln(
        'Firebase configuration does not contain $package. Found: ${names.join(', ')}',
      );
      exitCode = 1;
      return;
    }

    final destination = File(
      Platform.environment['GOOGLE_SERVICES_JSON_DEST'] ??
          'android/app/google-services.json',
    ).absolute;
    destination.parent.createSync(recursive: true);
    staging = destination.parent.createTempSync('.firebase-config-');
    File('${staging.path}${Platform.pathSeparator}validated.json')
        .writeAsBytesSync(bytes, flush: true);
    File('${staging.path}${Platform.pathSeparator}validated.json')
        .renameSync(destination.path);
    stdout.writeln('Decoded google-services.json for package $package.');
  } on FormatException {
    stderr.writeln('Invalid Firebase configuration.');
    exitCode = 1;
  } on FileSystemException {
    stderr.writeln('Could not save the validated Firebase configuration.');
    exitCode = 1;
  } finally {
    staging?.deleteSync(recursive: true);
  }
}

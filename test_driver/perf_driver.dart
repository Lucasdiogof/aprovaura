import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Writes the harness result to `build/perf/<PERF_LABEL>_<PERF_NAME>.json`.
/// See docs/PERFORMANCE.md.
Future<void> main() => integrationDriver(
  onScreenshot:
      (String name, List<int> bytes, [Map<String, Object?>? args]) async {
        final dir = Directory('build/perf/shots')..createSync(recursive: true);
        File('${dir.path}/$name.png').writeAsBytesSync(bytes);
        return true;
      },
  responseDataCallback: (data) async {
    final label = Platform.environment['PERF_LABEL'] ?? 'run';
    final name = Platform.environment['PERF_NAME'] ?? 'perf';
    final dir = Directory('build/perf')..createSync(recursive: true);
    File(
      '${dir.path}/${label}_$name.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
  },
);

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads a real font before the tests of every file.
///
/// The letters of the default test font are all as wide as they are high, so
/// text that fits on a phone would overflow in tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final roboto = File('$fonts/Roboto-Regular.ttf').readAsBytesSync();
  for (final family in ['Roboto', 'SpaceMono']) {
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(roboto)));
    await loader.load();
  }
  await testMain();
}

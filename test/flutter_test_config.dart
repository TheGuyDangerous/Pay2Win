import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

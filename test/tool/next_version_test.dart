import 'package:flutter_test/flutter_test.dart';

import '../../tool/next_version.dart';

void main() {
  test('the first release uses the version of the pubspec', () {
    expect(
      nextVersion(pubspec: 'name: x\nversion: 1.0.0+1\n', tags: []),
      (name: '1.0.0', build: 2),
    );
  });

  test('the patch number goes up from the newest tag, compared as numbers', () {
    expect(
      nextVersion(
        pubspec: 'version: 1.0.9+4',
        tags: ['v1.0.9', 'v1.0.10', 'v1.0.2'],
      ),
      (name: '1.0.11', build: 5),
    );
  });

  test('a newer version in the pubspec starts a new series', () {
    expect(
      nextVersion(pubspec: 'version: 1.1.0+7', tags: ['v1.0.12']),
      (name: '1.1.0', build: 8),
    );
  });

  test('an older version in the pubspec does not go back', () {
    expect(
      nextVersion(pubspec: 'version: 1.0.0+3', tags: ['v2.3.4']),
      (name: '2.3.5', build: 4),
    );
  });

  test('other tags are ignored and the build number is optional', () {
    expect(
      nextVersion(
        pubspec: 'version: 1.0.0',
        tags: ['nightly', 'v9.0.0-beta.1', '', 'v1.0.0'],
      ),
      (name: '1.0.1', build: 1),
    );
  });

  test('a pubspec without a version is an error', () {
    expect(
      () => nextVersion(pubspec: 'name: x', tags: []),
      throwsFormatException,
    );
  });
}

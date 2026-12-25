// Works out the version of the next release.
//
//   dart tool/next_version.dart <released pubspec.yaml> < list-of-git-tags
//
// Prints name=, build= and tag= lines in the format of $GITHUB_OUTPUT.
// The logic has no package imports, so it runs before `flutter pub get`.
import 'dart:io';
import 'dart:math';

/// A release version: the `1.2.3` name and the build number behind `+`.
typedef ReleaseVersion = ({String name, int build});

final _pubspecVersion =
    RegExp(r'^version:\s*(\d+\.\d+\.\d+)(?:\+(\d+))?\s*$', multiLine: true);
final _releaseTag = RegExp(r'^v?(\d+\.\d+\.\d+)$');

/// Returns the version to release after [tags], given the text of the pubspec
/// that is on the main branch.
///
/// A version name in the pubspec that is newer than every tag is used as it is,
/// which is how to start a new minor or major version. Otherwise the patch
/// number of the newest tag goes up by one. The build number always goes up.
ReleaseVersion nextVersion({
  required String pubspec,
  required Iterable<String> tags,
}) {
  final match = _pubspecVersion.firstMatch(pubspec);
  if (match == null) {
    throw const FormatException('No "version: x.y.z+n" line in the pubspec');
  }
  final current = _parse(match[1]!);
  final build = int.parse(match[2] ?? '0') + 1;

  final released = [
    for (final tag in tags)
      if (_releaseTag.firstMatch(tag.trim()) case final tagMatch?)
        _parse(tagMatch[1]!),
  ]..sort(_compare);

  if (released.isEmpty || _compare(current, released.last) > 0) {
    return (name: current.join('.'), build: build);
  }
  final [major, minor, patch] = released.last;
  return (name: '$major.$minor.${patch + 1}', build: build);
}

List<int> _parse(String name) => name.split('.').map(int.parse).toList();

int _compare(List<int> a, List<int> b) {
  for (var i = 0; i < min(a.length, b.length); i++) {
    final order = a[i].compareTo(b[i]);
    if (order != 0) return order;
  }
  return 0;
}

void main(List<String> args) {
  final tags = <String>[];
  for (String? line; (line = stdin.readLineSync()) != null;) {
    tags.add(line!);
  }
  final next = nextVersion(
    pubspec: File(args.single).readAsStringSync(),
    tags: tags,
  );
  stdout
    ..writeln('name=${next.name}')
    ..writeln('build=${next.build}')
    ..writeln('tag=v${next.name}');
}

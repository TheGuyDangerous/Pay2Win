import 'dart:io';
import 'dart:math';

typedef ReleaseVersion = ({String name, int build});

final _pubspecVersion =
    RegExp(r'^version:\s*(\d+\.\d+\.\d+)(?:\+(\d+))?\s*$', multiLine: true);
final _releaseTag = RegExp(r'^v?(\d+\.\d+\.\d+)$');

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

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs tool/publish_version.sh in a clone of a local repository.
void main() {
  final script = File('tool/publish_version.sh').absolute.path;
  late Directory folder;

  String run(String command, List<String> args, {String directory = 'ci'}) {
    final result = Process.runSync(
      command,
      args,
      workingDirectory: '${folder.path}/$directory',
      environment: {
        'GIT_CONFIG_GLOBAL': '/dev/null',
        for (final role in ['AUTHOR', 'COMMITTER']) ...{
          'GIT_${role}_NAME': 'Test',
          'GIT_${role}_EMAIL': 'test@example.com',
        },
      },
    );
    expect(result.exitCode, 0, reason: '$command $args\n${result.stderr}');
    return (result.stdout as String).trim();
  }

  String git(String args, {String directory = 'ci'}) =>
      run('git', args.split(' '), directory: directory);

  void publish(String name, int build) => run('bash', [script, name, '$build']);

  /// Commits [version] to main from another clone, as a merge would.
  void pushVersion(String version) {
    git('pull -q origin main', directory: 'other');
    File('${folder.path}/other/pubspec.yaml')
        .writeAsStringSync('name: x\nversion: $version\n');
    git('commit -qam change', directory: 'other');
    git('push -q origin HEAD:main', directory: 'other');
  }

  String versionAt(String ref) =>
      git('show $ref:pubspec.yaml', directory: 'origin').split('version: ').last;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('publish_version_test');
    for (final name in ['origin', 'other']) {
      Directory('${folder.path}/$name').createSync();
      git('init -q -b main${name == 'origin' ? ' --bare' : ''}',
          directory: name);
    }
    git('remote add origin ../origin', directory: 'other');
    File('${folder.path}/other/pubspec.yaml')
        .writeAsStringSync('name: x\nversion: 1.0.0+1\n');
    git('add .', directory: 'other');
    git('commit -qm first', directory: 'other');
    git('push -q origin HEAD:main', directory: 'other');
    git('clone -q origin ci', directory: '.');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('pushes one commit that starts no workflow, and its tag', () {
    publish('1.0.0', 2);
    expect(versionAt('main'), '1.0.0+2');
    expect(git('log --format=%s main', directory: 'origin'),
        'Release v1.0.0 [skip ci]\nfirst');
    expect(git('rev-parse v1.0.0', directory: 'origin'),
        git('rev-parse main', directory: 'origin'));
  });

  test('a second run for the same version changes nothing', () {
    publish('1.0.0', 2);
    final main = git('rev-parse main', directory: 'origin');
    git('checkout -q main');
    publish('1.0.0', 2);
    expect(git('rev-parse main', directory: 'origin'), main);
  });

  test('a run that waited for another release goes on from it', () {
    pushVersion('1.0.0+2');
    publish('1.0.1', 3);
    expect(versionAt('main'), '1.0.1+3');
    expect(versionAt('v1.0.1'), '1.0.1+3');
  });

  test('keeps a version that was raised on main during the build', () {
    pushVersion('1.10.0+1');
    publish('1.9.1', 3);
    expect(versionAt('v1.9.1'), '1.9.1+3');
    expect(versionAt('main'), '1.10.0+3');
  });
}

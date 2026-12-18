import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('public package metadata is ready for release', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final readme = File('README.md').readAsStringSync();
    final license = File('LICENSE').readAsStringSync();
    final changelog = File('CHANGELOG.md').readAsStringSync();
    expect(pubspec, contains('name: cloud_kit_database'));
    expect(pubspec, contains('version: 0.1.0'));
    expect(pubspec, contains("publish_to: 'none'"));
    expect(license, contains('MIT License'));
    expect(license, contains('Copyright (c) 2026 GunLabs'));
    expect(
      readme,
      contains('https://github.com/GunLabs/cloud_kit_database.git'),
    );
    expect(readme, contains('ref: v0.1.0'));
    expect(readme, isNot(contains('packages/cloud_kit_database')));
    expect(readme, isNot(contains('../../')));
    expect(readme, isNot(contains('docs/_workspace')));
    expect(changelog, contains('## 0.1.0'));
    expect(changelog, isNot(contains('工作区')));
  });
}

@TestOn('windows')
library;

import 'package:flutter_bin/src/windows/version_reader.dart';
import 'package:test/test.dart';

import 'pe_fixture_builder.dart';

void main() {
  test('diag: no fixed file info', () {
    final path = writeTempImage(buildPeImage(fileVersion: null));
    final reader = WindowsVersionReader();
    print('DIAG nofixed readMetadata=${reader.readMetadata(path)}');
    final withFixed = writeTempImage(buildPeImage());
    print('DIAG fixed readMetadata=${reader.readMetadata(withFixed)}');
  });
}

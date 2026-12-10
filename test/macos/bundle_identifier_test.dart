import 'dart:convert';
import 'dart:io';

import 'package:flutter_bin/macos.dart';
import 'package:test/test.dart';

import 'bundle_fixture.dart';

void main() {
  String bundleWithIdentifier(String valueElement) =>
      bundleFromBytes(utf8.encode(
          '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
          '<key>CFBundleIdentifier</key>$valueElement'
          '</dict></plist>'));

  for (final fixture in ['full_binary.plist', 'full_xml.plist']) {
    test('reads CFBundleIdentifier from $fixture', () async {
      expect(
          await readBundleIdentifier(bundleFrom(fixture)), 'com.example.test');
    });
  }

  test('a path inside the bundle reads that bundle\'s identifier', () async {
    final bundle = bundleFrom('full_binary.plist');

    expect(await readBundleIdentifier('$bundle/Contents/MacOS/test'),
        'com.example.test');
  });

  test('a multi-byte identifier in an XML plist is decoded as UTF-8', () async {
    final bundle = bundleWithIdentifier('<string>com.example.café</string>');

    expect(await readBundleIdentifier(bundle), 'com.example.café');
  });

  test('an empty identifier is returned as an empty string, not null',
      () async {
    expect(
        await readBundleIdentifier(bundleWithIdentifier('<string></string>')),
        '');
  });

  test('an absent identifier is null', () async {
    expect(await readBundleIdentifier(bundleFrom('partial_xml.plist')), isNull);
  });

  test('a non-string identifier is null', () async {
    expect(
        await readBundleIdentifier(
            bundleWithIdentifier('<integer>7</integer>')),
        isNull);
  });

  test('a missing plist is null', () async {
    final tmp = Directory.systemTemp.createTempSync('flutter_bin_macos');
    addTearDown(() => tmp.deleteSync(recursive: true));

    expect(await readBundleIdentifier('${tmp.path}/Empty.app'), isNull);
  });

  test('a corrupt binary plist is null', () async {
    final bundle = bundleFromBytes(
        [...'bplist00'.codeUnits, 0xFF, 0x00, 0x13, 0x37, 0xDE, 0xAD]);

    expect(await readBundleIdentifier(bundle), isNull);
  });
}

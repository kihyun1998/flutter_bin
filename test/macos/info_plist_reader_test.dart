import 'dart:convert';
import 'dart:io';

import 'package:flutter_bin/flutter_bin.dart';
import 'package:flutter_bin/src/macos/flutter_bin_macos.dart';
import 'package:flutter_bin/src/macos/info_plist_reader.dart';
import 'package:test/test.dart';

import 'bundle_fixture.dart';

void main() {
  final plugin = FlutterBinMacOS();

  for (final fixture in ['full_binary.plist', 'full_xml.plist']) {
    test('reads full metadata from $fixture', () async {
      final bundle = bundleFrom(fixture);

      expect(await plugin.getBinaryFileVersion(bundle), '1.2.3');

      final md = await plugin.getBinaryFileMetadata(bundle);
      expect(md.version, '1.2.3');
      expect(md.productName, 'Test Product');
      expect(md.fileDescription, 'Test File Description');
      expect(md.legalCopyright, '© 2026 Test Company');
      expect(md.originalFilename, 'test');
      expect(md.companyName, isNull);
    });
  }

  test('absent string fields are null', () async {
    final bundle = bundleFrom('partial_xml.plist');

    expect(await plugin.getBinaryFileVersion(bundle), '9.9');

    final md = await plugin.getBinaryFileMetadata(bundle);
    expect(md.version, '9.9');
    expect(md.productName, 'Partial Product');
    expect(md.fileDescription, isNull);
    expect(md.legalCopyright, isNull);
    expect(md.originalFilename, isNull);
    expect(md.companyName, isNull);
  });

  test('a value stated as an empty string is empty, not null', () async {
    final bundle = bundleFromBytes(utf8.encode(
        '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
        '<key>CFBundleShortVersionString</key><string></string>'
        '<key>CFBundleName</key><string></string>'
        '</dict></plist>'));

    expect(await plugin.getBinaryFileVersion(bundle), '');
    final md = await plugin.getBinaryFileMetadata(bundle);
    expect(md.version, '');
    expect(md.productName, '');
    expect(md.fileDescription, isNull);
  });

  test('a value that is not a string is null', () async {
    final bundle = bundleFromBytes(utf8.encode(
        '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
        '<key>CFBundleShortVersionString</key><integer>3</integer>'
        '<key>CFBundleName</key><true/>'
        '</dict></plist>'));

    expect(await plugin.getBinaryFileVersion(bundle), isNull);
    final md = await plugin.getBinaryFileMetadata(bundle);
    expect(md.version, isNull);
    expect(md.productName, isNull);
  });

  test('CFBundleVersion alone is not a version', () async {
    final bundle = bundleFromBytes(utf8.encode(
        '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
        '<key>CFBundleVersion</key><string>1234</string>'
        '</dict></plist>'));

    expect(await plugin.getBinaryFileVersion(bundle), isNull);
    expect((await plugin.getBinaryFileMetadata(bundle)).version, isNull);
  });

  test('an already-resolved Contents/Info.plist path still reads', () async {
    final bundle = bundleFrom('full_binary.plist');

    final version =
        await plugin.getBinaryFileVersion('$bundle/Contents/Info.plist');
    expect(version, '1.2.3');
  });

  test('an executable path inside the bundle reads the bundle plist', () async {
    final bundle = bundleFrom('full_binary.plist');

    expect(await plugin.getBinaryFileVersion('$bundle/Contents/MacOS/test'),
        '1.2.3');
  });

  for (final shortVersion in ['1.2.3.4', '2.0', '1.2.3-beta']) {
    test('returns CFBundleShortVersionString $shortVersion unchanged',
        () async {
      final bundle = bundleFromBytes(utf8.encode(
          '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>'
          '<key>CFBundleShortVersionString</key><string>$shortVersion</string>'
          '</dict></plist>'));

      expect(await plugin.getBinaryFileVersion(bundle), shortVersion);
      expect(
          (await plugin.getBinaryFileMetadata(bundle)).version, shortVersion);
    });
  }

  test('a corrupt binary plist yields null version and empty metadata',
      () async {
    // Valid bplist00 magic but garbage body -> parse throws -> null/empty.
    final bundle = bundleFromBytes(
        [...'bplist00'.codeUnits, 0xFF, 0x00, 0x13, 0x37, 0xDE, 0xAD]);

    expect(await plugin.getBinaryFileVersion(bundle), isNull);
    expectAllNull(await plugin.getBinaryFileMetadata(bundle));
  });

  test('a malformed XML plist yields null version and empty metadata',
      () async {
    final bundle = bundleFromBytes(
        '<?xml version="1.0"?><plist><dict><key>oops'.codeUnits);

    expect(await plugin.getBinaryFileVersion(bundle), isNull);
    expectAllNull(await plugin.getBinaryFileMetadata(bundle));
  });

  test('missing plist yields null version and empty metadata', () async {
    final tmp = Directory.systemTemp.createTempSync('flutter_bin_macos');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final bundle = '${tmp.path}/Empty.app'; // no Contents/Info.plist inside

    expect(await plugin.getBinaryFileVersion(bundle), isNull);

    expectAllNull(await plugin.getBinaryFileMetadata(bundle));
  });

  test('the metadata map has exactly the BinaryFileMetadataJsonKey keys', () {
    final metadata =
        MacOSInfoPlistReader().readMetadata(bundleFrom('full_binary.plist'));

    expect(metadata.keys.toSet(),
        BinaryFileMetadataJsonKey.values.map((e) => e.key).toSet());
  });
}

void expectAllNull(BinaryFileMetadata md) {
  expect(md.version, isNull);
  expect(md.productName, isNull);
  expect(md.fileDescription, isNull);
  expect(md.legalCopyright, isNull);
  expect(md.originalFilename, isNull);
  expect(md.companyName, isNull);
}

import 'package:flutter_bin/flutter_bin.dart';
import 'package:test/test.dart';

void main() {
  // The canonical metadata key contract. The pure-Dart readers (Windows FFI,
  // macOS Info.plist) build their maps with exactly these keys, and
  // `BinaryFileMetadataJsonKey` is the single source of truth for them. This
  // literal list is written independently of the enum so a drift on either
  // side fails the test rather than passing by construction.
  const canonicalKeys = <String>[
    'version',
    'productName',
    'fileDescription',
    'legalCopyright',
    'originalFilename',
    'companyName',
  ];

  test('BinaryFileMetadataJsonKey defines exactly the canonical channel keys',
      () {
    expect(
      BinaryFileMetadataJsonKey.values.map((e) => e.key).toList(),
      canonicalKeys,
    );
  });

  test('fromJson maps every canonical key onto its field', () {
    final json = {for (final key in canonicalKeys) key: 'val_$key'};
    final metadata = BinaryFileMetadata.fromJson(json);

    expect(metadata.version, 'val_version');
    expect(metadata.productName, 'val_productName');
    expect(metadata.fileDescription, 'val_fileDescription');
    expect(metadata.legalCopyright, 'val_legalCopyright');
    expect(metadata.originalFilename, 'val_originalFilename');
    expect(metadata.companyName, 'val_companyName');
  });

  test('fromJson reads every missing key as null', () {
    final metadata = BinaryFileMetadata.fromJson({});

    expect(metadata.version, isNull);
    expect(metadata.productName, isNull);
    expect(metadata.fileDescription, isNull);
    expect(metadata.legalCopyright, isNull);
    expect(metadata.originalFilename, isNull);
    expect(metadata.companyName, isNull);
  });

  test('fromJson keeps a null value as null and an empty value as empty', () {
    final metadata = BinaryFileMetadata.fromJson({
      BinaryFileMetadataJsonKey.version.key: null,
      BinaryFileMetadataJsonKey.productName.key: '',
    });

    expect(metadata.version, isNull);
    expect(metadata.productName, '');
  });

  test('the constructor leaves every field it is not given null', () {
    final metadata = BinaryFileMetadata(productName: 'Only');

    expect(metadata.productName, 'Only');
    expect(metadata.version, isNull);
    expect(metadata.companyName, isNull);
  });
}

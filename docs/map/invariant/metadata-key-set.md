# Metadata key set

## The fact
Once a reader can read the file, the keys of its metadata map equal `BinaryFileMetadataJsonKey.values.map((e) => e.key)`: `version`, `productName`, `fileDescription`, `legalCopyright`, `originalFilename`, `companyName`. An absent value stays under its key as `null` (ADR-0006). A file the reader cannot read gives `{}`. Source: [ADR-0002](../../adr/0002-dart-enum-is-canonical-channel-key-source.md).

## Why it is cross-cutting
Each reader writes the keys as its own string literals, and `BinaryFileMetadata.fromJson` reads them through the enum. Nothing links the literals to the enum, and a mismatched key silently becomes `null` because `fromJson` reads a missing key as absent. ADR-0002 Consequences: "the safety net is the test on each platform, not the type system." Those tests are named under Discovery history.

## Territories it holds in
- [Metadata model](../territory/metadata-model.md): `binary_file_metadata.dart — BinaryFileMetadataJsonKey` (the source)
- [Windows OS view](../territory/windows-os-view.md): `version_reader.dart — _metadataStringFields`, plus the literal `'version'` in `readMetadata`
- [macOS Info.plist](../territory/macos-info-plist.md): `info_plist_reader.dart — MacOSInfoPlistReader.readMetadata`

## What a violation looks like
After a rename on one side, that field is `null` on one platform and correct on the other. No error is raised.

## Discovery history
- ADR-0002, from the method-channel era (C++/Swift literals).
- Reading at `d06da3b`: `test/models/binary_file_metadata_test.dart` pins the enum to a literal list, but no test compares either reader's map keys to the enum. The per-platform guards ADR-0002 relied on (`docs/method-channel-contract.md — What guards it`) were removed in 3.0.0; that section and ADR-0002 say so since 2026-12-10 (#39).
- #38 (2026-12-10) restored the guard as one Dart test per reader, each comparing its map's key set to the enum: `test/macos/info_plist_reader_test.dart` on a fixture plist (any host), and `test/windows/version_reader_test.dart` on a `buildPeImage` image, which runs on Windows only (`@TestOn('windows')`). At #38 the Windows image needed a fixed file version, since `readMetadata` then emitted `'version'` only when it had one; since #48 it emits the key as `null` instead. Renaming one key turned each test red (mutation-checked 2026-12-10: macOS locally, Windows in PR #61's CI, "does not contain 'productName'").

## Where it will recur
Any function that returns a `Map<String, String?>` destined for `BinaryFileMetadata.fromJson`. Grep with `git grep -n "fromJson(" -- lib/`.

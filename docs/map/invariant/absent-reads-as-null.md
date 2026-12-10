# Absent reads as null

## The fact
A path that is missing, unreadable, or not a recognised binary, or a file that carries no version data, yields an empty result and never throws: `null` from a single-value read, `{}` or `[]` from a collection read, and a `BinaryFileMetadata` whose fields are all `null`. In `BinaryFileMetadata` and in every reader's metadata map, a value the source does not carry is `null` and one it states as the empty string is `''` ([ADR-0006](../../adr/0006-absent-is-null-empty-is-empty-string.md)). One exception: `PeVersionResource.fixedFileVersion` and `fixedProductVersion` are `''` when the image has no fixed file info, and `toBinaryFileMetadata` maps that `''` to `null` (maintainer judgement, kept out of #48, 2026-12-10). The only exception is `UnsupportedError` on unsupported platforms. Source: `FlutterBin.getBinaryFileVersion` and `getBinaryFileMetadata` docs, and `readPeVersionResource` doc ("Never throws for malformed input").

## Why it is cross-cutting
Each reader implements it its own way, with no shared helper:
- Windows OS view: `GetFileAttributesW` check, then the size and info calls; any failure returns `nullptr` (`WindowsVersionReader._loadVersionInfo`).
- macOS: an `existsSync` check, then `catch (_)` around read and parse (`MacOSInfoPlistReader._load`).
- PE image view: `_within` bounds on every read, plus catches of `FileSystemException` and `RangeError` (`readPeVersionResources`, `parsePeVersionResources`).

Each reader also decides null against `''` its own way:
- Windows OS view: a failed `VerQueryValue` is `null`, a successful one with length 0 is `''` (`WindowsVersionReader._queryStringSubBlock`); `_queryString` stops at the first table that has the key.
- macOS: `MacOSInfoPlistReader._string` passes a `String` through and reads anything else as `null`.
- PE image view: `PeVersionResource.value` returns the first table's value, `''` included; `toBinaryFileMetadata` maps an empty `fixedFileVersion` to `null`.
- Model: `BinaryFileMetadata.fromJson` reads a missing key as `null`.

Callers write one null check per call. A reader that starts throwing breaks them on one platform only, and a reader that fills `''` for an absent value hides the difference ADR-0006 draws.

## Territories it holds in
- [Windows OS view](../territory/windows-os-view.md): `WindowsVersionReader._loadVersionInfo`, `_queryString`, `_queryStringSubBlock`
- [macOS Info.plist](../territory/macos-info-plist.md): `MacOSInfoPlistReader._load`, `_string`
- [PE image view](../territory/pe-image-view.md): `readPeVersionResources`, `parsePeVersionResources`, `PeVersionResource.value`, `toBinaryFileMetadata`
- [Metadata model](../territory/metadata-model.md): `BinaryFileMetadata.fromJson` and the constructor
- [Platform dispatch](../territory/platform-dispatch.md): the public doc comments state it

## What a violation looks like
An exception from `getBinaryFileMetadata` for a missing or corrupt file on one platform, where the others return empty. Or a field that is `''` on one platform and `null` on another for the same absent value; or, on Windows, an empty value in the first table skipped in favour of another language's.

## Discovery history
- Reading at `d06da3b`. Tests cover each site: `info_plist_reader_test.dart` ("missing plist", "corrupt binary plist", "malformed XML plist") and the `pe_version_reader_test.dart` group "returns null instead of throwing". The Windows FFI path is covered only on Windows (`version_reader_test.dart`).
- Until 4.0.0 an absent field read `''`, the same as an empty one. [ADR-0006](../../adr/0006-absent-is-null-empty-is-empty-string.md) (maintainer judgement, 2026-12-10) made it `null`; #48 implemented it, and the note was renamed from "Absent reads as empty". The tests that pin it: `binary_file_metadata_test.dart` ("fromJson reads every missing key as null"), `info_plist_reader_test.dart` ("absent string fields are null", "a value stated as an empty string is empty, not null", "a value that is not a string is null"), `pe_version_reader_test.dart` ("toBinaryFileMetadata() reports absent fields as null"), and on Windows only `version_reader_test.dart` ("a string absent from every table is null", "the first table that has the key wins, even when its value is empty", "a resource without fixed file info has a null version").

## Where it will recur
Any new reader, and any new I/O or parse step inside an existing one. If a function reads a caller-supplied path, it is subject to this.

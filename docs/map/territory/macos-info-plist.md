# macOS Info.plist

## What it is
Reads version and metadata on macOS by resolving a path to the bundle's `Contents/Info.plist` and parsing it in Dart, either binary `bplist00` or XML. There is no FFI and no native code.

## Governing decisions
- [ADR-0005](../../adr/0005-version-is-returned-as-the-source-states-it.md): it passes `CFBundleShortVersionString` through unchanged, by decision (see [Version is as the source states it](../invariant/version-is-as-the-source-states-it.md)). ADR-0003 had assumed the value was already semver. Apple specifies three period-separated integers, digits and periods only (Bundle Resources, `CFBundleShortVersionString`, read raw 2026-10-30), and this reader returns whatever the bundle carries anyway. Bundles routinely break that rule: on a macOS 26.6.2 runner, 183 of 217 installed apps carry another shape, most of Apple's own two-part (`TextEdit` `1.20`, `Mail` `16.0`), Chrome four-part (`156.0.8078.48`), and one none at all (2026-10-30). ADR-0005 records the same split.
- [ADR-0002](../../adr/0002-dart-enum-is-canonical-channel-key-source.md) governs the map keys.
- The bundle identifier is public through its own library, `package:flutter_bin/macos.dart`, as one top-level function, `readBundleIdentifier` (maintainer judgement, 2026-12-09, #57). They were shown three surfaces: this one; exporting `MacOSInfoPlistReader` whole, which would make `readVersion`, `readMetadata` and the constructor's `PlistParser` (an outside package's type) public API; and a method on `FlutterBin`, which would put a macOS-only value on the cross-platform API with no Windows equivalent. A key in the metadata map was not offered: it would break the [Metadata key set](../invariant/metadata-key-set.md) and could not tell an absent identifier from an empty one. The call did not cover any other `Info.plist` key; each one added to `macos.dart` is its own call. It returns a `Future`, as every public read of a path in the package does (`getBinaryFileVersion`, `readPeVersionResource`); that part was derived, not decided by the maintainer.
- Path resolution no longer matches the removed Swift plugin (maintainer judgement, 2026-10-26, #36). The Swift resolver, which the 3.0.0 port copied, dropped the last two components whenever a `Contents` segment appeared anywhere in the path. That broke the README's `Contents/MacOS/<exe>` form, any bundle under a folder named `Contents`, and nested helper apps, and `Outer.app/Contents/Helper.app` silently returned the outer app's plist. The maintainer was shown a 13-input comparison of that rule against the innermost-`.app` rule: every input that resolved correctly before resolves identically after. They chose to drop parity and ship it as 3.1.1, a patch. The call did not cover non-`.app` bundle types.

## Design model
From the source:
- `resolveInfoPlistPath` uses `p.posix` explicitly so it resolves the same way from a Windows test host. The bundle root is the **innermost** path segment with the `.app` extension, and `Contents/Info.plist` is appended to it. A path with no `.app` segment is treated as the bundle root itself. So the bundle, any path inside it, and a nested helper `.app` each resolve to their own bundle's plist.
- Why the innermost `.app`: a helper app inside another app (`Outer.app/Contents/Helpers/Helper.app`) has its own `Info.plist`, and the innermost bundle is the one the path names. macOS does the same for executables: run from inside a helper `.app` under `Contents/Helpers`, `Contents/Library/LoginItems` or `Contents/Frameworks/F.framework/Versions/A/Helpers`, an executable's `Bundle.main` is that helper, not the outer app, and the resolver returns the same plist for all four paths (one-off macOS 26.6.2 runner, 2026-10-30, #45). `Bundle(path:)` returns nil for any file path, so Apple offers no rule for a non-executable file inside a bundle; the innermost `.app` is this package's choice there.
- Binary and XML are routed by the `bplist00` magic. XML is UTF-8-decoded before `PlistParser.parseXml`, because the auto-detecting entrypoint mangles multi-byte UTF-8 such as `©` (`MacOSInfoPlistReader._load` comment). Still true at `plist_parser` 0.3.0: `PlistParser.parseBytes` decodes XML with `String.fromCharCodes`, and `©` comes back as `Â©` (run 2026-10-30, Dart 3.13.7).
- `readBundleIdentifier` returns `CFBundleIdentifier` through the same `_load`: `null` when the plist cannot be read, the key is absent or the value is not a string, and `''` only when the bundle states it empty. Unlike `readMetadata`, it keeps absent and empty apart, which is the distinction #48 asks the metadata fields for.
- Field map: `version` ← `CFBundleShortVersionString`, `productName` ← `CFBundleName`, `fileDescription` ← `CFBundleGetInfoString`, `legalCopyright` ← `NSHumanReadableCopyright`, `originalFilename` ← `CFBundleExecutable`, `companyName` ← `''` (`readMetadata`).
- A value that is not a string reads as `''` (`_string`).
- Input bound: the whole plist file is read (`readAsBytesSync`), and nothing caps its size.

## Code
- `lib/macos.dart` (public library, exports `readBundleIdentifier` only)
- `lib/src/macos/info_plist_reader.dart — resolveInfoPlistPath, readBundleIdentifier, MacOSInfoPlistReader, MacOSInfoPlistReader.readBundleIdentifier, MacOSInfoPlistReader.readVersion, MacOSInfoPlistReader.readMetadata, MacOSInfoPlistReader._load, MacOSInfoPlistReader._isBinaryPlist`
- `lib/src/macos/flutter_bin_macos.dart — FlutterBinMacOS`
- Tests: `test/macos/info_plist_path_test.dart`, `test/macos/info_plist_reader_test.dart`, `test/macos/bundle_identifier_test.dart` (through `package:flutter_bin/macos.dart`), the shared temp-bundle builder `test/macos/bundle_fixture.dart` and fixtures (any host), and `test/macos/real_bundle_macos_test.dart` (`@TestOn('mac-os')`).

## Reference behaviour
- Apple's `Info.plist` key documentation (`CFBundle*`), which is binding and summarized (`docs/agents/thegraph.md`). There is no pinned copy in the repo.

## Cross-cutting invariants
- [Version is as the source states it](../invariant/version-is-as-the-source-states-it.md)
- [Metadata key set](../invariant/metadata-key-set.md)
- [Absent reads as empty](../invariant/absent-reads-as-empty.md)

## Blast radius
- [Metadata model](metadata-model.md): the map keys are string literals that must equal the enum's.
- [Release](release.md): `lib/macos.dart` is one of the exported libraries, so a symbol added to its `show` list is a release decision. The README's "macOS Bundle Identifier" section and CHANGELOG describe `readBundleIdentifier`.
- [Release](release.md): the README's "File Path Formats → macOS" documents which paths callers may pass, and this resolver decides whether they work.

## Known holes / open
- **Only `.app` bundles are recognised.** Inside an app, a `.appex` and a `.framework` (or any path within them) resolve to the enclosing `.app`'s plist, where macOS names the `.appex` itself as the bundle (`Bundle.main` of its executable) and `Bundle(path:)` opens the framework with its own identifier; measured on a macOS 26.6.2 runner, 2026-10-30. Outside an app such a path has no `.app` segment, so it is treated as a bundle root and gets `Contents/Info.plist` appended, which is wrong for a versioned framework, whose plist is under `Versions/<v>/Resources/`.
- **Three entries of the field map above read keys whose meaning differs from the field name.** `CFBundleGetInfoString` is obsolete: Apple's archived key reference says `NSHumanReadableCopyright` replaces it (Cocoa Keys, updated 2018-06-04), and the current Bundle Resources reference no longer lists it. `CFBundleExecutable` is "the name of the bundle's executable file", not the file's original name. `CFBundleName` is "a user-visible short name" of up to 15 characters, which the system may show only when `CFBundleDisplayName` is not set (Bundle Resources, read raw 2026-10-30). On a macOS 26.6.2 runner, 27 of 217 installed apps set `CFBundleGetInfoString` (2026-10-30). Tracked: #51.
- **A non-string value reads as `''`** (`_string`), or `null` from `readVersion` and `readBundleIdentifier`, so it cannot be told from an absent key. Tracked: #48.

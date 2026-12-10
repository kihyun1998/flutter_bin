# Windows OS view

## What it is
Reads a Windows binary's version resource the way the OS reports it: `dart:ffi` calls into `version.dll` (`GetFileVersionInfoSizeW`, `GetFileVersionInfoW`, `VerQueryValueW`) and `kernel32.dll` (`GetFileAttributesW`). It answers *"what does the OS report for this file?"* The answer follows MUI satellites, depends on the locale, and only finds the numeric `RT_VERSION` id `1`. This note also owns the platform-independent version-info helpers in `version_info.dart`, which the PE image view uses too.

## Governing decisions
- [ADR-0005](../../adr/0005-version-is-returned-as-the-source-states-it.md): `version` is all four parts of the fixed file version. It supersedes ADR-0003, which dropped the revision.
- [ADR-0004](../../adr/0004-pe-image-view-is-a-separate-api.md): this reader stays the only Windows source behind `getBinaryFileMetadata`. The image view is never substituted for it and never used as a fallback.
- Maintainer judgement, 2026-12-10, #50: `_queryString` reads one string table per field, `040904B0` first, then each language `\VarFileInfo\Translation` lists, taking the first table that has the key. The caller is not told which table a value came from, and fields can come from different tables. Options shown: keep and document (kept), report the source language, return every table from this view. The image view already returns every table (`PeStringTable`), so this view stays single-table. The README "Two Views" section states it.
- Maintainer judgement, 2026-12-10, #52: a string table that neither `040904B0` nor `\VarFileInfo\Translation` names is never queried, so a file whose only table is such a one reads every string field as absent (Translation lists `0409 04E4`, the only table is `000004B0`). Options shown: keep and document (kept), a third step that walks the remaining tables of the block `GetFileVersionInfoW` returns, measure on real binaries first. Kept because it matches the #50 judgement that this view reads `040904B0` then the translation list only, and the image view already reports every table. How often real binaries hit it is unmeasured. The README "Two Views" section states it.
- Maintainer judgement, 2026-12-10, #49: the OS view does not expose the product version, neither `dwProductVersion*` nor the `ProductVersion` string. Options shown: keep out and document (kept), a Windows-only function like `readBundleIdentifier` in `macos.dart`, a `productVersion` field on `BinaryFileMetadata`. Kept out because the image view already has `fixedProductVersion` and every string, and the cross-platform model has no clean macOS key for it. The source of `version` was already settled by ADR-0005. The README note under the metadata table states both.
- [ADR-0001](../../adr/0001-standalone-windows-native-test-harness.md) is deprecated: it governed a C++ harness that 3.0.0 (#23) removed. Marked 2026-12-10, #39.

## Design model
From the source and ADR-0004:
- String lookup tries `\StringFileInfo\040904B0\<key>` first. If that fails, it tries each `\VarFileInfo\Translation` entry, formatted as lowercase `%04x%04x` (`WindowsVersionReader._queryString`, `stringFileInfoSubBlock`). The doc comments describe this as a port of the removed C++ plugin's order.
- `version` comes from `VS_FIXEDFILEINFO.dwFileVersionMS/LS` through `formatFullVersion`, all four parts. Only those two DWORDs are read, but the full `_VsFixedFileInfo` layout is declared so the offsets are right. System DLLs carry equal file and product versions, so only a synthetic image whose two differ shows which pair is read (`test/windows/version_reader_test.dart`, mutation-tested 2026-10-26).
- `readMetadata` returns every key once `version.dll` loads the version block, and `{}` when it does not. A resource without `VS_FIXEDFILEINFO` (`wValueLength` 0 on `VS_VERSIONINFO`) is one `version.dll` does not load, strings included, so the OS view reads such an image as having nothing to read (measured on CI's `windows-latest`, 2026-12-10, PR #62: `readMetadata` gave `{}` where the same image with fixed info gave every field); the image view still reads its strings. A string field is the value of the first table that has the key, `''` when that table states it empty, or `null` when no tried table has it (ADR-0006). `_queryStringSubBlock` reads `VerQueryValue` succeeding with a length of 0 as an empty value and a failed call as an absent one. A string the PE fixture builder writes as `''` carries `wValueLength` 0, the case this distinction is for, and `version.dll` reports it as success with length 0 (CI's `windows-latest`, 2026-12-10, PR #62); whether real resource compilers write empty strings that way is not measured.
- Memory is arena-scoped per call (`using`). Nothing outlives a call.
- Known divergence from the image view: `mstsc.exe` reports `originalFilename` as `mstsc.exe.mui` here (ADR-0004; `test/windows/real_pe_windows_test.dart`).
- `version_info.dart` has no `dart:ffi` or `dart:io`, so its tests run on every CI host. `fixedVersionParts` is the single split, with `formatFullVersion` (4 parts) on top. The 3-part `formatFixedVersion` was removed with ADR-0005.
- Input bound: the buffer size comes from `GetFileVersionInfoSizeW`. The OS bounds it.

## Code
- `lib/src/windows/version_reader.dart — WindowsVersionReader, WindowsVersionReader.readVersion, WindowsVersionReader.readMetadata, WindowsVersionReader._loadVersionInfo, WindowsVersionReader._queryFixedFileInfo, WindowsVersionReader._queryString, _metadataStringFields, _VsFixedFileInfo`
- `lib/src/windows/version_info.dart — fixedVersionParts, formatFullVersion, stringFileInfoSubBlock`
- `lib/src/windows/flutter_bin_ffi_windows.dart — FlutterBinFfiWindows`
- Tests: `test/windows/version_reader_test.dart` and `test/windows/real_pe_windows_test.dart` (both `@TestOn('windows')`), and `test/windows/version_info_test.dart` (any host).

## Reference behaviour
- Microsoft's PE / `VS_VERSIONINFO` / `VerQueryValue` documentation, which is binding and summarized (`docs/agents/thegraph.md`). There is no pinned copy in the repo.

## Cross-cutting invariants
- [Version is as the source states it](../invariant/version-is-as-the-source-states-it.md)
- [Metadata key set](../invariant/metadata-key-set.md)
- [Absent reads as null](../invariant/absent-reads-as-null.md)

## Blast radius
- [PE image view](pe-image-view.md): it uses `formatFullVersion` and `fixedVersionParts`, so a change to the split changes both views' versions. ADR-0004 also promises the two views pick the same leaf (id `1`).
- [Metadata model](metadata-model.md): `_metadataStringFields` keys must equal the enum keys.
- [Platform dispatch](platform-dispatch.md): the constructor opens DLLs, so it must only be built on Windows.

## Known holes / open
**None.**

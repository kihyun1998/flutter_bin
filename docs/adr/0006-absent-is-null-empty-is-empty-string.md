# Absent is null, empty is the empty string

Status: accepted. Supersedes the absence convention settled in #5.

Every metadata value a reader reports is either the value the source states, an
**Empty value** (`''`, the source states the empty string), or an **Absent
value** (`null`, the source carries no such value). `BinaryFileMetadata`'s six
fields become `String?`. This is a maintainer judgement (2026-12-10, #48), not a
derivation: it reopens #5, which made every absent field `''`, under #47's
principle that readers do not invent values.

## What it settles

- `BinaryFileMetadata.fromJson` reads a missing key as `null`, and
  `PeVersionResource.toBinaryFileMetadata()` reports a missing string as
  `null`, so both Windows views and macOS answer alike.
- macOS `companyName` is always `null`: `Info.plist` has no equivalent key.
- A plist value that is not a string is `null`, as `readVersion` and
  `readBundleIdentifier` already report it. It is not converted to a string.
- macOS `version` is `CFBundleShortVersionString` only. A bundle without it has
  no version, even when it carries `CFBundleVersion`, which is a build number,
  not the release version.
- The Windows OS view stops at the first language table that has the key and
  returns its value, `''` included. It no longer falls through to another
  language when the value is empty (#52's second case).
- A file with nothing to read still yields a `BinaryFileMetadata`, with every
  field `null`. The return type does not become nullable, and no reader throws
  for it.

## Considered Options

- **Keep `''` and document it.** Rejected: absent and empty stay
  indistinguishable, and `getBinaryFileVersion` (`null`) and
  `BinaryFileMetadata.version` (`''`) keep disagreeing about the same value.
- **Keep `String` and add a set of the fields that are present.** Rejected: two
  layers for one fact, and a caller who ignores the set is back to `''`.
- **`String?` fields (chosen).** A breaking change, taken in 4.0.0, the release
  that collects #47's breaking changes. The compiler shows every caller site
  that has to handle `null`.

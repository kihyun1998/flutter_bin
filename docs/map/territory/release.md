# Release

## What it is
Everything that turns the source into what consumers get, and keeps it green: the pub package (`pubspec.yaml`, `.pubignore`), the user-facing docs that ship with it (`README.md`, `CHANGELOG.md`), CI, and the publish workflow.

## Governing decisions
No ADR covers versioning, publishing or CI. The breaking-change discipline shows only in the CHANGELOG (3.0.0, ADR-0003's 2.0.0 note).
- The additive `readBundleIdentifier` (#57) ships in `4.0.0 (unreleased)`, not in a separate 3.2.0 (maintainer judgement, 2026-12-10, #57). On 2026-12-09 the maintainer had placed it in a `3.2.0 (unreleased)` section, shown that the consumer that asked is on `^3.1.0` and that shipping 3.2.0 means cutting a release without #37's breaking change; they reversed that the next day. A `^3.1.0` consumer gets it by moving to 4.0.0. `pubspec.yaml`'s version is left as it is.

## Design model
From the files:
- The public surface is three libraries: `lib/flutter_bin.dart` (OS view), `lib/pe.dart` (image view, an explicit `show` list) and `lib/macos.dart` (macOS bundle values with no cross-platform field, an explicit `show` list, #57). `lib/src/` is private by convention, but tests import it directly.
- `.pubignore` keeps `docs/`, `CLAUDE.md`, `GLOSSARY.md`, `flutter_bin.iml`, `CODE.md`/`codemd*`, `build/` and `.dart_tool/` out of the archive. `docs/map/` is excluded as part of `docs/`. `example/macos` and `example/windows` ship whole, so the example still builds from the archive (maintainer judgement, 2026-12-10, at the 4.0.0 pub-ready; until then this note wrongly said most of them were excluded).
- `pubspec.yaml`'s `description` stays within 60–180 characters: pana, pub.dev's scorer, took 10 of 160 points for the 206-character one (pana 0.23.19, 2026-12-10).
- CI (`.github/workflows/ci.yml`): on Ubuntu, Windows and macOS it runs `dart format --set-exit-if-changed`, `dart analyze` and `dart test`. `@TestOn` annotations route each platform's real-binary tests to its runner. A second job builds the example on Windows and macOS. Flutter is pinned through `FLUTTER_VERSION`.
- No lockfile is committed. Dependencies are resolved from `pubspec.yaml` alone (#35).
- Dependabot (`.github/dependabot.yml`): root pub weekly with `increase-if-necessary`, ungrouped; `/example` pub and `github-actions` monthly, each as one group; every PR labelled `needs-triage`. Without a lockfile, `increase-if-necessary` opens a root PR only when a release falls outside the caret, which at `0.x` means every minor. Such a PR raises the floor for consumers, so each one stays a single decision. Nothing ships from `example/`, so its PRs are grouped (#35). The CI Flutter pin (`FLUTTER_VERSION`) is an env value, not an action version, so Dependabot never bumps it.
- Dependabot's first run, 2026-10-24, matched the configuration: two ungrouped root PRs, each crossing its caret (#43 `lints` `^5.0.0` → `^6.1.0`, #44 `plist_parser` `^0.2.7` → `^0.3.0`), one `actions` group PR (#41 `actions/checkout` 5 → 7), one `example` group PR (#42), each labelled `needs-triage`. The root PRs rewrote the constraint floor, which is what `increase-if-necessary` on `pub` is documented to do.
- `CHANGELOG.md` can carry an unreleased section ahead of `pubspec.yaml`'s version: `4.0.0 (unreleased)` collected the breaking changes of the 4.0.0 theme while the package stayed at 3.1.1, so callers adapt once (commit 14e117a, 2026-10-26; #47). At the 4.0.0 release the never-published `3.1.1` section was folded into `4.0.0` (maintainer judgement, 2026-12-10), since pub.dev went from 3.1.0 to 4.0.0.
- The release bar is `pub-ready` (`docs/agents/thegraph.md — Release`).
- Publishing is pub.dev's automated publishing from GitHub Actions (`.github/workflows/publish.yml`): pushing a tag `v<version>` runs `dart pub publish --force`, authenticated by a short-lived OIDC token, so no pub.dev credential is stored in the repository. On pub.dev the package's admin page allows repository `kihyun1998/flutter_bin`, tag pattern `v{{version}}` and `push` events, with no GitHub environment required (set by the maintainer, 2026-12-10). The tag must equal `pubspec.yaml`'s `version`, and pub.dev rejects a run not started by a tag ([dart.dev, Automated publishing](https://dart.dev/tools/pub/automated-publishing), read 2026-12-10). With no environment required, anyone with push access to the repository can publish by pushing a tag.
- The workflow runs no `dart pub get`, and sets up Dart, not Flutter: `dart pub get` also resolves `example/`, which needs the Flutter SDK, and fails; `dart pub publish` resolves the root package only. Measured 2026-12-10 with Dart 3.14.3 and no Flutter: `dart pub get` failed on `integration_test from sdk`, and `dart pub publish --dry-run` passed with 0 warnings. `dart-lang/setup-dart`'s reusable `publish.yml`, which the dart.dev page recommends, was not used, and not read.

## Code
- `pubspec.yaml`, `.pubignore`, `CHANGELOG.md`, `README.md`, `analysis_options.yaml`
- `.github/workflows/ci.yml — jobs.test, jobs.example`
- `.github/workflows/publish.yml — jobs.publish`
- `.github/dependabot.yml — updates`

## Reference behaviour
**None.**

## Cross-cutting invariants
- [Version is as the source states it](../invariant/version-is-as-the-source-states-it.md): the README and CHANGELOG state the contract to consumers.

## Blast radius
- [Example app](example-app.md): CI's `example` job builds it, so a dependency or API change that breaks the example turns CI red.
- [Windows OS view](windows-os-view.md): `pubspec.yaml`'s `ffi` constraint. A bump changes the binding layer every Win32 call goes through, and only the `@TestOn('windows')` tests exercise it.
- [macOS Info.plist](macos-info-plist.md): the `plist_parser` and `path` constraints. A `plist_parser` bump can make the UTF-8 pre-decode in `MacOSInfoPlistReader._load` unnecessary, or break it.
- [Platform dispatch](platform-dispatch.md), [PE image view](pe-image-view.md) and [macOS Info.plist](macos-info-plist.md): they own the three exported libraries, so any change to their public symbols is a release decision.

## Known holes / open
**None.**

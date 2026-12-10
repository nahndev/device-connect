---
name: release
description: Cut a release <version> - push a release-<version> branch, bump versions on master, and open the next changelogs/<next-version> folder. Use when asked to release/cut a version.
---

# Release

Input: `<version>` (the version being released, semver without `v`, e.g. `0.2.0`) and `<next-version>` (the next version in progress). Ask for either if not given.

Tickets of `<version>` already live in `changelogs/<version>/` (see `/ticket`).

## Version files

| File | Field |
| --- | --- |
| `pubspec.yaml` | `version: <version>+<build>` — keep the `+<build>` part and increase it by 1 (MSIX and Store need a growing build number) |
| `packages/*/pubspec.yaml` | `version: <version>` |
| `packages/windows_core/native/WindowsCore/WindowsCore.csproj` | `<Version><version></Version>` |
| `packages/windows_core/native/WindowsCore/Common/CommonExports.cs` | the string returned by `wc_version` |

Edit only these fields; keep the rest and formatting untouched.

## Rules

1. Start from `master`; stop and report on any failure. Do not force anything.
2. This is the only flow allowed to leave `master` (the "work on master" rule in `RULE.md` does not apply here); always return to `master` at the end.
3. Commits are Conventional Commits.

## Pre-checks

- `flutter analyze` and `flutter test` pass.
- Endpoints and Mercure event names in `config/production.env` match the backend (no placeholder left).

## Steps

1. **Checkout release branch** — `git checkout -b release-<version>`.
2. **Commit and push** — if the tree has pending changes, `git add -A` and commit `chore(release): prepare <version>`; then `git push -u origin release-<version>`.
3. **Back to master** — `git checkout master`.
4. **Bump version** — set `<version>` in every file of *Version files*; `git commit -m "chore(release): bump version to <version>"`.
5. **Open next version** — `mkdir -p changelogs/<next-version>` with an empty `.gitkeep`; `git commit -m "chore(release): open changelogs for <next-version>"`; then `git push`.
6. **Bump to next version** — set `<next-version>` in the same files (build number +1 again); `git commit -m "chore(release): bump version to <next-version>"`; then `git push`.

## Report

State the branch name, the files bumped, the new changelog folder and the commit hashes. Remind that the Store build is made on Windows: `flutter build windows --dart-define-from-file=config/production.env` then `dart run msix:create`.

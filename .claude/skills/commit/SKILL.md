---
name: commit
description: Commit pending changes as Conventional Commits, split into logical commits by scope. Use when asked to commit.
---

# Commit

## Rules

- Message: Conventional Commits — `type(scope): subject` (`feat`, `fix`, `chore`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `revert`); enforced by the hook in `.claude/settings.json`.
- Scope in `kebab-case`: `pairing`, `connection`, `printers`, `print-jobs`, `diagnostics`, `tray`, `native`, `config`, `changelog`, `release`.

## Steps

1. Verify base on `/RULE.md`; run `flutter analyze` and `dart format --set-exit-if-changed lib test` when Dart files changed.
2. Review all changes: `git status`, `git diff`, `git diff --staged`.
3. Group the changes into logical commits; if the user named specific files or scope, commit only those.
4. For each group: stage its paths, then commit with a message following the rules above. Add a body only when the reason is not obvious from the summary.
5. Run `git status` to confirm the tree is clean (or only holds intentionally excluded files).

## Report

List each commit as `<hash> <message>` and any files left uncommitted with the reason.

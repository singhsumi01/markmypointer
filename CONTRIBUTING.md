# Contributing to MarkMyPointer

Thanks for helping. MarkMyPointer is open source, and we welcome:

- **Issues** for bugs, unclear wording and feature ideas.
- **Pull requests** for fixes and improvements.
- **Discussions** for design questions and anything you want to talk through first.

**Do not report security vulnerabilities publicly.** Send them privately as described in
[SECURITY.md](SECURITY.md). Public issues, pull requests and discussions are not the place for them.

## Before you start

1. Search existing issues and discussions first.
2. For a larger change, open a discussion or an issue so we can agree on the approach.

## Commit messages

Commit messages must not credit an AI tool as an author, co-author or contributor, and must not contain a
"Generated with" line. Enable the commit check once in your clone:

```bash
git config core.hooksPath .githooks
```

The same check runs on GitHub for every push and pull request and shows a failed check if a commit breaks the rule.
It blocks a merge only when branch protection requires it.

## Development

```bash
swift build -c release       # compile
./scripts/bundle.sh          # build build/MarkMyPointer.app
```

Requirements: macOS 13 or later and the Command Line Tools. Xcode is not needed.

## Code rules

- Use the design tokens. Colours, spacing, radius, type size and metrics live in
  `Sources/MarkMyPointer/UITheme.swift`. Defaults live in `Preferences.swift`. Product copy and links live in
  `AppInfo.swift`. Do not add literal values to views.
- Every user-facing setting goes through `PreferenceControls`, so Settings and the welcome steps stay the same.
- Do not add permissions the app does not need, network calls beyond the update check, logging of user data, or secrets.
- Keep changes small and focused on one thing.
- Check UI changes on screen. Say in the pull request what you checked and what you could not check.
- Add an entry to [CHANGELOG.md](CHANGELOG.md) under the next version.

## Pull request checklist

- [ ] It builds with `swift build -c release`.
- [ ] `./scripts/bundle.sh` produces a working app.
- [ ] The change is described in the pull request, with screenshots for visual changes.
- [ ] `CHANGELOG.md` has an entry.
- [ ] No secrets, personal data or local files are included.
- [ ] The change does not fix a security vulnerability. If it does, coordinate it privately first (see SECURITY.md).

## Licence

By contributing, you agree that your contribution is released under the [MIT License](LICENSE).

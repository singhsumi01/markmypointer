# AGENTS.md

This file is published in the repository at the owner's request. `CLAUDE.md` is the local-only file and is
never pushed. Do not put secrets, personal data or local paths in this file.

## Project

MarkMyPointer is a macOS menu bar app that draws a ring around the pointer. Swift and AppKit, no third-party
dependencies, built with Swift Package Manager and bundled by `scripts/bundle.sh`. The code layout is in
`ARCHITECTURE.md`. The public guide is `README.md`.

## Build and check

- `swift build -c release`, then `./scripts/bundle.sh`. Test the bundle, not the bare binary.
- For any UI change, look at the result on screen before you report it as done. If a check cannot run,
  say so in the report and in the pull request.
- Never leave test flags, debug logs or `TEMP` markers in the source. Check with `grep -rn "TEMP\|DBG" Sources`.

## Code rules

- Keep values in their homes: colours, spacing, radius, type size and metrics in `UITheme.swift`; defaults and
  valid ranges in `Preferences.swift`; product copy and links in `AppInfo.swift`. No literal numbers or colours
  in views.
- Every user-facing setting goes through `PreferenceControls`, so Settings and the welcome steps stay the same.
- Do not add permissions, network calls, logging of user data, or secrets.
- The only external links are the About section's website button and the release page opened from the update check.
- The update check makes one GET request to GitHub's release API, once a day and on demand. Nothing identifying is sent.

## Documentation rule (every change)

After every change to code, settings, behaviour or the build, update these files in the same branch, before you
commit:

- `CHANGELOG.md`: add the change under the next version, in "Added", "Changed", "Fixed", "Removed" or "Security".
  Keep the `[Unreleased]` heading empty; finished work goes straight into a version heading.
- `README.md`: update every user-facing statement that the change affects (features, install, settings, privacy).
- `ARCHITECTURE.md`: update the layout, runtime pieces, diagrams and design rules the change affects.
- `SECURITY.md`: update the guarantees and audit notes if the change touches data, permissions or network use.

A change with no documentation update is not finished.

## Git workflow

1. Never commit to `main` directly. Start a branch from `main`:
   - `feat/<short-name>` for a feature, `fix/<short-name>` for a bug, `docs/<short-name>` for docs only,
     `release/<version>` for a release.
2. Commit in small steps. Use this message format:

   ```
   <type>: <short summary, imperative, 72 characters or fewer>

   <what changed and why, in plain words. List the notable points.>
   ```

   Never add Claude, or any AI tool, as a co-author or contributor. Do not add a "Generated with" line to commit messages, pull requests, releases or docs.

   Types: `feat`, `fix`, `docs`, `refactor`, `perf`, `security`, `build`, `chore`.
3. Push the branch and open a pull request into `main`. The pull request description has:
   - **Summary:** what changed and why.
   - **Changes:** a list of the notable points.
   - **Verification:** what was built, what was checked on screen, and what could not be checked.
   - **Docs updated:** which of the four documentation files changed.
4. Merge the pull request into `main` only after its checks pass. Use a merge commit so the branch history stays
   visible. Delete the branch after the merge.

## Versioning

- Semantic versions `MAJOR.MINOR.PATCH` (for example `1.0.0`). Tags are `vMAJOR.MINOR.PATCH`.
- `CFBundleShortVersionString` is the version. `CFBundleVersion` is the build number. Both are set at the top of
  `scripts/bundle.sh`.
- Build number format: `YYYYMMDD.NN` (for example `20261217.01`), where `NN` is a two-digit counter for builds on
  the same day. Each shipped build must have a higher number than the one before.
- Pre-1.0 releases may change behaviour between minor versions. From 1.0.0, a breaking change needs a major bump.
- Never reuse or move a published tag.

## Release (when asked)

1. Move the version's entries into a heading `## [X.Y.Z] - YYYY-MM-DD` in `CHANGELOG.md`. Keep `[Unreleased]` empty.
2. Set `VERSION` and `BUILD` in `scripts/bundle.sh`. Update the README if the install steps changed.
3. Build the release, check the app on screen, and create the archive:
   ```bash
   ./scripts/bundle.sh
   ditto -c -k --keepParent build/MarkMyPointer.app build/release/MarkMyPointer-X.Y.Z-macOS.zip
   (cd build/release && shasum -a 256 MarkMyPointer-X.Y.Z-macOS.zip > SHA256SUMS)
   ```
4. Commit the release changes on a `release/X.Y.Z` branch and merge it into `main` through a pull request.
5. Tag the merge commit `vX.Y.Z` and push the tag.
6. Create the GitHub release with `gh release create vX.Y.Z` and attach the zip and `SHA256SUMS`. Mark it as
   Latest. Use these sections in the notes:
   - **What's new in X.Y.Z:** the changelog entries, grouped by theme.
   - **Download and install:** the zip, the first-open note (the app is not notarised yet), and the checksum command
     `shasum -a 256 -c SHA256SUMS`.
   - **Security:** a link to `SECURITY.md` and the private reporting route.
7. In the same release branch, update every version name in `README.md` (the install steps and the Versions example) to the new version.
8. Do not publish a release or push a tag without asking the user first, unless they have said to go ahead for this
   specific release.

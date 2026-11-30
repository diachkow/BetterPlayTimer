---
name: release
description: Publish a new BetterPlayTimer version to CurseForge and GitHub Releases by pushing a version tag, or build a dry-run package. Use when the owner asks to release, publish, ship, tag a version, or cut a beta or alpha.
---

# Release

A pushed tag `v*` starts `.github/workflows/release.yml`. It runs `mise run check`, and then the BigWigs packager builds `BetterPlayTimer-<version>.zip` and uploads it to CurseForge and GitHub Releases. The packager fills `@project-version@` in the TOC from the tag, and uploads `CHANGELOG.md` as the changelog.

## Before you start

Stop and tell the owner if any of these fail:

- `git status` is clean, you are on `main`, and `main` is pushed.
- CI is green for `HEAD`: `mise exec -- gh run list --branch main --limit 1`.
- For CurseForge: `BetterPlayTimer.toc` has `## X-Curse-Project-ID: <id>` and `mise exec -- gh secret list` shows `CF_API_TOKEN`. Without them the release only reaches GitHub. The owner's setup steps are in `docs/CURSEFORGE_SETUP.md`.
- Every change under "Unreleased" in `CHANGELOG.md` is done by the definition in `CLAUDE.md`, including the in-game check.
- The TOC's `## Interface` matches the live client, so players don't see the addon flagged out of date.
  - The smoke scenario records the client's number. Run `mise run wow:run -- dev/scenarios/smoke.lua` (with the owner's go) and compare `records.interface` with the TOC.
  - If the client has patched, update `## Interface`, then re-pin the three sources in `scripts/fetch-types.ps1` to their branch heads (`git ls-remote <url> refs/heads/<branch>`).
  - Run `mise run check`, check the affected features in game, and commit that before releasing.

## Choose the version

Use Semantic Versioning, based on the "Unreleased" entries:

| Change | Bump | Example |
| --- | --- | --- |
| Only fixes | patch | `v1.2.3` → `v1.2.4` |
| New behaviour or options | minor | `v1.2.3` → `v1.3.0` |
| Something players must redo (settings reset, removed command) | major | `v1.2.3` → `v2.0.0` |

Before `v1.0.0`, bump the minor for anything that isn't a fix.

Pre-releases go to CurseForge's matching channel: `v1.3.0-beta.1` goes to beta and `v1.3.0-alpha.1` goes to alpha. Any tag without `alpha` or `beta` is a full release. Tell the owner which version you chose and why.

## Steps

1. In `CHANGELOG.md`, move the "Unreleased" entries under a new heading `## [X.Y.Z] - YYYY-MM-DD` (today's date) and leave "Unreleased" empty above it.
2. Run `mise run check`.
3. Commit `Release vX.Y.Z` and push it. Wait for CI to pass on that commit.
4. Push the tag **separately** from the commit. GitHub doesn't start a tag workflow when the tag arrives in the same push as a change to that workflow file.
   ```powershell
   git tag -a vX.Y.Z -m "BetterPlayTimer vX.Y.Z"   # annotated: the packager expects it
   git push origin vX.Y.Z
   ```
5. Watch the run:
   ```powershell
   mise exec -- gh run list --workflow release.yml --limit 1
   mise exec -- gh run watch <run id> --exit-status
   ```
6. Check the result:
   - `mise exec -- gh release view vX.Y.Z` shows the release with the zip attached.
   - Download the zip into the scratchpad and list it. It must have a single `BetterPlayTimer/` root folder holding the TOC, `src/`, `LICENSE` and `CHANGELOG.md`, and nothing from `dev/`, `tests/`, `scripts/`, `docs/` or any dot-folder.
   - If CurseForge was configured, the run log shows the upload. The file appears on the project's Files tab, possibly after CurseForge's review.
7. Report the version, the GitHub release URL and the CurseForge outcome to the owner.

## If something goes wrong

- **The check failed, or the run failed before anything was uploaded:** fix the problem on `main`, then move the tag: `git tag -d vX.Y.Z`, `git push origin :refs/tags/vX.Y.Z`, tag again and push again.
- **A file already reached CurseForge or GitHub Releases:** never reuse or move that tag. Fix the problem and release the next patch version.
- **"Resource not accessible by integration":** the workflow token lacks write access. Point the owner to step 5 of `docs/CURSEFORGE_SETUP.md`.

## Dry run

To inspect a package without publishing anything:

```powershell
mise exec -- gh workflow run release.yml --ref main
mise exec -- gh run list --workflow release.yml --limit 1
mise exec -- gh run download <run id> --name package --dir <scratchpad folder>
```

The packager runs with `-d` (no uploads) and the run keeps the zip as the `package` artifact. Without a tag on `HEAD` the version is the short commit hash.

## Trying a released build in the game

The dev junction and a CurseForge install both need the folder name `BetterPlayTimer`, so they can't sit side by side:

1. Remove the junction: `Remove-Item "<AddOns>\BetterPlayTimer"`. This removes only the link; the repo stays.
2. Install the release with the CurseForge app, or unzip it into AddOns, then restart the game or `/reload`.
3. When you're done, delete that folder and run `mise run wow:link` to restore the junction.

A folder linked or copied by hand shows up in the CurseForge app as a local addon, without updates.

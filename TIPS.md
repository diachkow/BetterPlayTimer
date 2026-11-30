# BetterPlayTimer — development and release tips

What addon authors commonly do, from the [BigWigs packager README](https://github.com/BigWigsMods/packager), the [warcraft.wiki.gg guides](https://warcraft.wiki.gg/wiki/Using_the_BigWigs_Packager_with_GitHub_Actions) and the CurseForge help pages. Nothing here has been tried on this machine yet.

## Develop from a link, not a copy

Keep the repository in `C:\Users\Admin\Projects\BetterPlayTimer` and link it into `C:\Games\World of Warcraft\_forever_\Interface\AddOns\BetterPlayTimer`. Edit the files, then `/reload` in game.

- The documented link is a symbolic link made with PowerShell `New-Item -ItemType SymbolicLink` ([Wowpedia](https://warcraft.wiki.gg/wiki/Symlinking_AddOn_folders)).
- A directory junction (`mklink /J`) is an untested alternative that avoids the admin requirement.

## Release by tag

Push a git tag. A GitHub Actions workflow runs the BigWigs packager, which zips the addon and uploads it to CurseForge (and optionally WoWInterface, Wago and GitHub Releases).

- It needs `## X-Curse-Project-ID` in the TOC and a CurseForge API token stored as a GitHub secret.
- The README and the wiki name that secret differently (`CF_API_TOKEN` vs `CF_API_KEY`). Check the packager's current docs when setting it up.
- A workflow file pushed in the same push as its tag does not trigger. Push another tag afterwards.

## Packaging rules

- The zip needs a single root folder named like the `.toc` file, with no version number in it (CurseForge upload guidance).
- `.pkgmeta` controls what is excluded from the package.

## Dev vs production on one machine

The folder name must match the TOC name, so a linked dev copy and a CurseForge-installed copy cannot sit side by side in the AddOns folder.

- Use the link for daily work.
- To test a released build, remove the link, install from CurseForge through the app, then put the link back.
- A hand-moved or linked folder shows up as a local addon in the CurseForge app, with no updates.

## Test a package without publishing

The packager can run locally with `-d` (skip upload), producing the zip to inspect.

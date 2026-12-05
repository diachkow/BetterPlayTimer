# CurseForge setup

One-time steps for the owner, so a pushed version tag can publish BetterPlayTimer to CurseForge. GitHub Releases need no setup: the release workflow uses the repository's built-in `GITHUB_TOKEN`.

Until these steps are done, a release would still run and create the GitHub release, but nothing would go to CurseForge.

## 1. Create the project

1. Sign in at <https://authors.curseforge.com> with the account that should own the addon.
2. Choose **Create Project**, game **World of Warcraft**, class **Addons**.
3. Fill in the form:
   - **Name:** BetterPlayTimer. The slug becomes `betterplaytimer`.
   - **Summary:** "A Pomodoro timer for WoW: Forever: alternate play and break phases, with an alert at each switch."
   - **Description:** [CURSEFORGE_DESCRIPTION.md](CURSEFORGE_DESCRIPTION.md), pasted with the editor set to Markdown. The gallery images are in [screenshots/](screenshots/); `dev/scenarios/gallery.lua` retakes them.
   - **License:** MIT.
   - **Source:** GitHub, `https://github.com/diachkow/BetterPlayTimer`.
   - **Category:** whatever fits best, for example a UI or miscellaneous category.
4. Submit. CurseForge moderates new projects, so the project may stay in review for a while before it goes public.

## 2. Note the project ID

Open the project page. The **About Project** box on the right shows the **Project ID**, a number such as `1234567`.

Give that number to the agent. It adds this line to `BetterPlayTimer.toc`, which tells the packager where to upload:

```toc
## X-Curse-Project-ID: 1234567
```

The ID isn't secret.

## 3. Create an API token

1. Go to <https://authors.curseforge.com/#/settings/api-tokens>.
2. Create a token, named for example `BetterPlayTimer GitHub Actions`.
3. Copy it. It's shown only once.

The token is secret. Don't paste it into a chat, a commit or an issue.

## 4. Store the token as a GitHub secret

The workflow reads the token from a repository secret named **`CF_API_TOKEN`**. Older packager docs call it `CF_API_KEY`; that name is deprecated.

From a terminal in the repo, with the `gh` that mise installs:

```powershell
mise exec -- gh secret set CF_API_TOKEN
```

Paste the token when asked. `gh` doesn't echo it.

Or in the browser: **Settings → Secrets and variables → Actions → New repository secret**, name `CF_API_TOKEN`.

## 5. Check the workflow permissions

The release workflow asks for `contents: write`, so it can create the GitHub release. If a release run fails with "Resource not accessible by integration", open **Settings → Actions → General → Workflow permissions** and choose **Read and write permissions**.

## 6. Tell the agent

Send the agent the project ID and say that the secret is set. It then:

1. adds `## X-Curse-Project-ID` to the TOC,
2. checks that `gh secret list` shows `CF_API_TOKEN`,
3. can do a dry run (`gh workflow run release.yml`, which builds the zip without uploading it), and
4. releases with the `release` skill when you ask for a release.

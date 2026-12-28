# Guide

DAL-gitgraph provides a desktop app (`DAL-gitgraph` / `dal-gitgraph`) and a terminal app (`dal-gitgraph-tui`) with the same graph, details, diffs, and Git actions.

## Opening repositories

### Desktop app

Choose **Open repository** to pick a trusted working tree or one of its subfolders. **Open by path** accepts absolute paths and home-relative paths starting with `~/`. Select **+** to open another tab. Click the DAL-gitgraph mark at the upper left or press **⌘T** (**Ctrl+T** on Ubuntu and Windows) to see all open tabs and recent folders.

Command-line options:

- `--repo PATH` — open a repository (repeatable)
- `--no-session` — skip reading and writing session state

On Ubuntu, the `.deb` package installs a desktop launcher and a private copy of wgpu-native; APT installs Git, Zenity, fonts, the Vulkan loader, and Mesa drivers. The app runs on Wayland or X11. Use **Open by path** if a desktop picker is unavailable. Links open through `xdg-open`.

On Ubuntu under WSL 2, install the Ubuntu package inside your Ubuntu 24.04 or 26.04 distribution and enable [WSLg](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps). Check that `$WAYLAND_DISPLAY` or `$DISPLAY` is set, and use Linux paths and your Linux Git configuration:

```sh
cd ~/projects/my-repository
dal-gitgraph --repo "$PWD"
```

WSLg has not been tested directly on Windows.

To try the app without touching a personal repository, run this in a source checkout. It creates a temporary repository with merge commits, branches, tags, three working trees, and a local bare remote without saving session state:

```sh
repo=$(./scripts/sample.sh)
set -- --no-session --repo "$repo" --repo "$repo/../Guide" --repo "$repo/../Waypoint QA" --repo "$repo"
case "$(uname -s)" in
    Darwin) open -n dist/DAL-gitgraph.app --args "$@" ;;
    Linux) dal-gitgraph "$@" ;;
esac
```

### Terminal app

Run `dal-gitgraph-tui` inside a repository, or pass one or more repository paths (or `--repo PATH`). It works over SSH or in an integrated terminal such as T3 Code and needs only Git and the C library, with no display.

- **Mouse**: click a commit to open it, click a branch label for its menu, right-click a commit for the commit menu, scroll with the wheel, and drag scrollbars or the lower edge of the details card to resize it.
- **Clipboard**: **y** and Copy menu items use OSC 52 where the terminal allows it. T3 Code's terminal does not support OSC 52, so single-line text is shown on screen: hold Shift, drag over it, and copy as usual.
- **Links**: when no local browser is available, opening a pull request copies its URL (or displays it in T3 Code so you can **⌘**-click or **Ctrl**-click it).
- **Icons and shapes**: rounded shapes and icons turn on automatically in T3 Code, Ghostty, WezTerm, and kitty. Pass `--icons on` in another terminal with a [Nerd Font](https://www.nerdfonts.com), or `--icons off` for the plain look.

## Working with Git

![Commit details open under their row](details.png)

- **History**: shows the newest commits first and never places a parent above its child. Click a row (or press **Enter** in the terminal) to open or close its details in place: hash, parents, people, date, message, and changed files. Merge details diff against the first parent.
- **Branches and authors**: toolbar dropdowns with a filter. Select any number of names or **Show All**. **Show Remote Branches** toggles remote branches. Filtering by authors hides connecting graph lines because of gaps between matching commits.
- **Search**: press **⌘F** (**Ctrl+F** on Ubuntu and Windows), click the magnifying glass, or press **/** in the terminal. Searches every commit in the chosen branches (not only loaded commits) by message, author, date (such as `2026-12-26` or `26 Dec 2026 17:42`), branch name, or commit hash prefix of any length. **Esc** clears the search.
- **Columns**: drag a header divider to resize. Right-click the header (or press **C** in the terminal) to hide or show columns.
- **Branch actions**: click or right-click a branch label (or press **b** in the terminal): check out, rename, delete, delete on the remote, push, merge, pull, rebase, create a pull request, select in the Branches dropdown, and copy the name. Deleting, merging, pulling, and rebasing ask for confirmation. Git refuses to delete a remote branch that gained commits since your last fetch.
- **Commit actions**: right-click a row on macOS or click **…** on hover (right-click or press **m** in the terminal): tag, branch, checkout, cherry-pick, revert, merge, rebase, reset, and copy. **Reset** lets you keep changes staged (soft), keep them unstaged (mixed), or discard them (hard).
- **Compare commits**: open one commit, then hold **⌘** (**Ctrl** on Ubuntu and Windows) and click another. In the terminal, open one commit, move to another, and press **x**.
- **Diffs**: click a file (or press **Enter** in the terminal) to view its diff. Switch between **Unified** and **Side by side**. Changed characters are highlighted within changed lines. Long lines wrap and unchanged lines collapse into a bar: click it to show all hidden lines, or use its arrows to reveal 20 lines at a time. Buttons beside the layout toggle wrapping and collapsing. These choices are saved.
- **Pull requests**: appear as numbered badges on branch labels (green open, grey draft, purple merged, red closed). Click a badge to open it on GitHub. **Create Pull Request…** fills in the destination branch from Settings and pushes first if the remote does not have the branch. Pull request features use the [GitHub CLI](https://cli.github.com) and require `gh auth login`.
- **Settings**: sets your global Git `user.name` and `user.email`, the destination branch for new pull requests in the current repository (defaulting to the remote's default branch), and update checks.
- **Conflicts**: an operation banner appears during merge, rebase, cherry-pick, and revert conflicts. Resolve and stage files in your editor, then choose **Continue**. **Abort** asks for confirmation and may discard conflict resolutions.
- **Out of scope**: staging, committing, stashes, and worktrees are left to your editor or Git.

## Keyboard shortcuts

### Desktop app

On Ubuntu and Windows, use **Ctrl** for **⌘**, **Shift** for **⇧**, and **Enter** for **Return**.

| Keys | Action |
| --- | --- |
| ⌘O / ⌘T / ⌘W | Open a folder, show projects, close a tab |
| ⇧⌘[ / ⇧⌘] | Previous or next project |
| ⌘N | Create a branch |
| ⌘F / ↑ / ↓ | Search every commit, open the previous or next commit |
| ⌘R | Refresh the active project |
| ⌘, | Settings |
| ⌘Return | Confirm an open form or settings dialog |
| Esc / ⌘/ | Dismiss or clear selection, show shortcuts |

### Terminal app

Press **?** at any time to open the shortcuts list, and **Esc** to dismiss a panel or clear search.

| Keys | Action |
| --- | --- |
| ↑ ↓ / j k | Move in the history, files, or message |
| Enter | Open or close a commit, or show a file's diff |
| Tab | Switch between history, files, and message |
| PgUp PgDn / g G | Page, top, bottom |
| m | Commit menu (right-click also opens it) |
| b | Branch menu (`←` `→` cycles labels on the commit) |
| x | Compare with the open commit |
| y | Copy the commit hash |
| / | Search every commit |
| B / A | Choose branches or authors |
| h | Show or hide remote branches |
| L | Load more commits |
| c / p / f | Create a branch, push, fetch |
| r | Refresh |
| [ / ] | Previous or next project |
| o / w | Open a project, close this one |
| C | Choose columns |
| s | Settings |
| v | In a diff: unified or side by side |
| z / a | In a diff: wrap lines, show the whole file |
| e / y | In a diff: open hidden lines, copy the patch |
| q | Quit |
| Mouse | Drag scrollbars and a details card's lower edge |

## Updates

DAL-gitgraph checks for a new version 15 seconds after startup and then once an hour. When one is available, a button appears beside the tabs: **Update** downloads it, and **Restart to update** installs it and reopens your repositories. Settings shows your version, provides **Check for updates**, and lets you disable automatic checks.

In-app updates use the [GitHub CLI](https://cli.github.com). Install `gh` and run `gh auth login` once. Downloading a release manually from [GitHub Releases](https://github.com/tejasPhaveri/DAL-gitgraph/releases/latest) does not require `gh`.

Before replacing anything, the app verifies that the release is newer, that its manifest (`update.json`) carries a valid Ed25519 signature from the project's key, and that the downloaded file matches the signed size and SHA-256 checksum. On macOS, Windows, and the Linux terminal app, it also runs the new binary once (`--version`) to verify that it starts; on Ubuntu desktop it checks the `.deb` package metadata. If any step fails, the installed version stays in place.

- **macOS and Windows**: the app replaces itself and relaunches.
- **Ubuntu desktop**: APT installs the `.deb` and your desktop asks for your password.
- **Terminal app on Linux**: replaces its own executable, and you start it again yourself. Keep the filename `dal-gitgraph-tui` so self-updates stay enabled. Run `dal-gitgraph-tui --self-update` to update without opening the interface.

## Behavior, limits, and settings

- DAL-gitgraph runs ordinary Git arguments with literal pathspecs and your existing Git configuration. Git hooks, filters, and credential helpers can run, so use trusted repositories. Remote operations run with terminal prompts disabled. There is no built-in login flow, clone wizard, force push, or conflict editor.
- While idle, the active repository refreshes locally about every 15 seconds, and pull requests refresh about every two minutes. DAL-gitgraph checks the repository root and `HEAD` before applying edits. Git's own locking and conflict rules still apply. Local branch deletion uses `git branch -d`.
- Patch capture is bounded at 4 MiB, with up to 12,000 displayed lines split into pages. Non-UTF-8 paths fail closed. Use Git directly for larger output or unsupported paths.

Open tabs, recent folders, column widths, diff view choices, pull request destinations, and update settings are saved in `session.json`:

- **macOS (desktop)**: `~/Library/Application Support/DAL-gitgraph/session.json`
- **Ubuntu (desktop)**: `~/.config/DAL-gitgraph/session.json` (honors an absolute `XDG_CONFIG_HOME`)
- **Windows (desktop)**: `%LOCALAPPDATA%\DAL-gitgraph\session.json`
- **Linux (terminal)**: `~/.config/DAL-gitgraph-tui/session.json` (separate from the desktop app; honors an absolute `XDG_CONFIG_HOME`)

Downloaded updates are staged in an `updates` (desktop) or `updates-tui` (terminal) directory inside the `DAL-gitgraph` config folder. Pass `--no-session` to skip reading and writing session state.

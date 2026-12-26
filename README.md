# DAL-gitgraph

DAL-gitgraph is a native Git client for Apple Silicon Macs. Its interface and Git integration are written in [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). It opens local working trees in project tabs and uses the Git executable on your Mac. You can run the app without installing Blood, an editor or a web runtime.

![DAL-gitgraph showing the commit graph and three project tabs in a temporary repository](docs/history.png)

## Get started

1. Use an Apple Silicon Mac with macOS 15 or later. Confirm that `git --version` works. The build was tested on macOS 27.3 with Apple Git 2.54.0.
2. Unzip `DAL-gitgraph-macOS-arm64.zip` and open `DAL-gitgraph.app`. This is an ad-hoc signed local build without a Developer ID or notarization. macOS may ask you to review a copy downloaded from the internet.
3. Choose **Open repository** and pick a trusted working tree. Selecting one of its subfolders also works. **Open by path** accepts an absolute path or a path starting with `~/`.
4. Select **+** to open another repository. Click the DAL-gitgraph mark at the upper left or use **⌘T** to see all open tabs and recent folders. Hover over an inactive tab to reveal its close button.

To try the app without touching a personal project, run the following from a built source checkout. It creates a temporary repository named Waypoint with branches, merge commits, tags, three working trees, a stash, a partially staged TypeScript file and a local bare remote. The command disables session persistence for this launch.

```sh
repo=$(./scripts/sample.sh)
open -n dist/DAL-gitgraph.app --args --no-session \
  --repo "$repo" --repo "$repo/../Guide" --repo "$repo/../Waypoint QA" --repo "$repo"
```

## Working with Git

- **History** shows commits in topological order. Click a row for its message, author, references and files, then a file to see its patch. Use **Compare with…** and choose a second commit to compare them. Merge details use the first parent. Hover over a row or open its details to find **…** for branch, tag, checkout, cherry-pick and revert actions.
- **Search** opens with **⌘F** or the magnifying glass. It covers the loaded commits by author, subject, date, reference or ID. Escape clears the search. **Load older commits** adds 180 at a time. Search results hide connecting lines across missing rows.
- **Branches and tags** share a picker. Click the current branch at the upper right or press **⌘B**. Select a name or click a graph badge to see actions such as switch, track, rename, merge, rebase and delete. Choose **Show history** to narrow the graph to that reference. Click **×** beside the reference to restore all branches.
- **[Changes](docs/changes.png)** separates staged and unstaged files. A partially staged file appears in both groups. Select an entry to review its diff and stage or unstage the file. Hover over a row for a **+** or **−** shortcut. Supported text files with multiple hunks also have per-hunk actions. Typing a commit message reveals the optional description. A commit includes only staged content.
- **[Worktrees](docs/worktrees.png)** lets you create a branch in a new folder or choose **Use existing branch…** when a local branch is free. The folder picker selects a parent directory. Open a linked worktree in a tab or switch to an existing tab. Use the row’s **…** menu to copy its path, reveal the folder, lock or unlock a linked worktree, or remove a clean linked directory. Removal leaves its branch in place.
- **Repository actions** are in **…** at the upper right. **Fetch** updates configured remotes, **Pull** requires a fast-forward and **Push** shows the remote and destination branch before publishing. The arrows next to the branch show incoming and outgoing commit counts when they are nonzero.
- **Stashes** in Changes include tracked and untracked changes. Applying one keeps the original entry.
- **Conflicts** show an operation banner for merge, rebase, cherry-pick and revert. Edit conflicted files in your editor, stage the resolution, then choose **Continue**. **Abort** asks for confirmation and may discard conflict resolutions.

### Keyboard shortcuts

| Keys | Action |
| --- | --- |
| ⌘O / ⌘T / ⌘W | Open a folder, show projects, close a tab |
| ⇧⌘[ / ⇧⌘] | Previous or next project |
| ⌘1 / ⌘2 / ⌘3 | History, changes, worktrees |
| ⌘B / ⌘N | Find a reference or create a branch |
| ⌘F / ↑ / ↓ | Search and inspect loaded commits |
| ⌘R | Refresh the active project |
| ⌘Return | Commit staged files in Changes or confirm an open form |
| Esc / ⌘/ | Dismiss or clear a selection, show shortcuts |

## Behavior and limits

DAL-gitgraph uses ordinary Git arguments, literal pathspecs and the existing Git configuration. Git hooks, filters and credential helpers can run, so use trusted repositories. Remote operations use your existing credentials with terminal prompts disabled. There is no built-in login flow, clone wizard, force push, hard reset or conflict editor.

The active repository refreshes locally about every 15 seconds while idle. DAL-gitgraph checks the repository root and HEAD before applying edits. It compares staged paths, modes and object IDs again before a commit, and checks hunk content before applying a partial change. These checks help detect changes from other clients. Git's own locking and conflict rules still apply. Branch deletion uses `git branch -d`. Removal is restricted to unlocked, non-current linked worktrees with no reported local or ignored files.

Open and recent folder paths and the active tab index are stored in `~/Library/Application Support/DAL-gitgraph/session.json`. If this file does not exist, DAL-gitgraph reopens tabs and recent folders from the previous version. It leaves the earlier session file untouched. Commit drafts are kept in memory per tab and disappear when a tab closes or the app quits. Use `--no-session` to skip reading and writing session state. You can repeat `--repo PATH` and select an initial page with `--changes` or `--worktrees`.

Patch capture is bounded at 4 MiB, with up to 12,000 displayed lines and 280 lines per page. Individual long lines are shortened. Partial staging is available for complete, supported text diffs. Binary, renamed, mode-changing and new files use whole-file actions. Non-UTF-8 paths fail closed. Use Git directly for unusually large output or unsupported paths.

## Build on macOS

Install Apple's command line developer tools and Git. The first build downloads the [pinned compiler archive](https://github.com/anomalyco/blood/releases/tag/v0.0.23), verifies its SHA-256 checksum, extracts it under `.build/toolchain` and fetches the packages pinned in `app/package.lock`. It leaves your shell profile unchanged.

```sh
make mac
make verify
open dist/DAL-gitgraph.app
```

`make mac` runs checks, lint and the native test suite, then builds and ad-hoc signs the release app and makes the Mac ZIP. `make verify` extracts the ZIP, checks the signature and linked libraries, renders fourteen views, runs a live window test and checks that sample refs and working state are unchanged. This needs a signed-in Mac desktop with Metal. `make test` runs the test suite separately. `make icon` rebuilds the bundled vector-derived icon with Swift and iconutil. `make source` packages the sources, scripts, notices and screenshots.

The project uses the Blood UI, UI app and desktop packages. Their license and notices ship under `assets/Blood` and in the app bundle.

## Windows status

[Blood's UI documentation](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/ui/README.md) classifies its Win32, Direct3D 12 and DirectWrite backend as experimental. The [Windows build guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md) distinguishes compiler support from desktop UI testing.

On the Mac, `make windows-check` successfully generated Windows x64 LLVM IR and compiled all generated modules to AMD64 COFF objects. This verifies the Blood code generation path. The native Windows C modules, SDK link, window, Git for Windows behavior and packaging remain unverified. There is no Windows executable in this release.

The included `scripts/check-windows.ps1` is a separate native build and window smoke test for a Windows machine. It needs Blood 0.0.23, Git, Clang, LLD, Visual Studio C++ Build Tools and the Windows SDK. Run it from PowerShell in an x64 Native Tools environment. It builds a release executable and opens a disposable Git repository.

```powershell
pwsh -File .\scripts\check-windows.ps1
```

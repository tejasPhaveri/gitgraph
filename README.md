# DAL-gitgraph

DAL-gitgraph is a native Git client for Apple Silicon Macs and Ubuntu desktops. Its interface and Git integration are written in [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). It opens local working trees in project tabs and uses the Git executable on your system. You can run the app without installing Blood, an editor or a web runtime.

![DAL-gitgraph showing the commit graph and three project tabs in a temporary repository](docs/history.png)

## Install

Download the package for your machine from [GitHub Releases](https://github.com/DevAccel-Labs/DAL-gitgraph/releases/latest). The release also includes SHA-256 checksums and a source archive.

### macOS on Apple Silicon

Use macOS 15 or later with Git available. Unzip `DAL-gitgraph-macOS-arm64.zip` and open `DAL-gitgraph.app`. The app uses an ad hoc signature. It has no Developer ID signature or Apple notarization. macOS may ask you to review a downloaded copy. You can also build locally using the instructions below.

### Ubuntu 24.04 and 26.04 LTS

Run `dpkg --print-architecture`. Choose the `amd64` package for x86-64 or the `arm64` package for ARM64. From the folder containing the downloaded file, run

```sh
sudo apt update
sudo apt install "./dal-gitgraph_0.2.0_$(dpkg --print-architecture).deb"
dal-gitgraph
```

The package installs a desktop launcher and a private copy of wgpu-native. APT installs Git, Zenity, fonts, the Vulkan loader and Mesa drivers. The app uses Wayland or X11. The release tests exercise both window systems with Mesa software rendering. Use **Open by path** if a desktop picker is unavailable. Links open through `xdg-open`.

### Ubuntu under WSL 2

Install the same Ubuntu package **inside your Ubuntu 24.04 or 26.04 distribution**. Use [Microsoft’s WSL GUI setup](https://learn.microsoft.com/en-us/windows/wsl/tutorials/gui-apps) to enable WSLg. This graphical app needs a display. If neither `$WAYLAND_DISPLAY` nor `$DISPLAY` is set, check WSLg before launching. Use your Linux Git configuration and Linux paths.

```sh
cd ~/projects/my-repository
dal-gitgraph --repo "$PWD"
```

The release tests covered X11 and Wayland in Ubuntu containers. WSLg has not been tested directly on Windows.

### Open a project

Choose **Open repository** and pick a trusted working tree or one of its subfolders. **Open by path** also accepts absolute paths and home-relative paths starting with `~/`. Select **+** to open another repository. Click the DAL-gitgraph mark at the upper left or use **⌘T** on macOS or **Ctrl+T** on Ubuntu to see all tabs and recent folders.

To explore without touching a personal project, run the following in a source checkout. It creates a temporary repository with merge commits, branches, tags, three working trees and a local bare remote. The app skips session persistence for this launch.

```sh
repo=$(./scripts/sample.sh)
set -- --no-session --repo "$repo" --repo "$repo/../Guide" --repo "$repo/../Waypoint QA" --repo "$repo"
case "$(uname -s)" in
    Darwin) open -n dist/DAL-gitgraph.app --args "$@" ;;
    Linux) dal-gitgraph "$@" ;;
esac
```

## Working with Git

- **History** shows the newest commits first and never places a parent above its child. Click a row to open its details in place: hash, parents, people, date, message and changed files. Click it again to close them. Merge details use the first parent.
- **Branches** and **Authors** in the toolbar are dropdowns with a filter. Choose as many names as you like, or **Show All**. **Show Remote Branches** includes or hides remote branches. Commits of chosen authors show without connecting lines because the graph has gaps between them.
- **Search** opens with **⌘F** or the magnifying glass. It covers every commit in the chosen branches, not only the loaded ones. Type part of a message, an author, a date such as `2026-12-26` or `26 Dec 2026 17:42`, a branch name, or the start of a commit hash of any length. Escape clears the search.
- **Columns** resize when you drag a divider in the table header. Right-click the header to hide or show columns.
- **Branch actions** open when you click or right-click a branch label: check out, rename, delete, delete on the remote, push, merge, pull or rebase, create a pull request, select in the Branches dropdown and copy the name. Deleting, merging, pulling and rebasing ask first. Git refuses to delete a remote branch that gained commits since your last fetch.
- **Commit actions** open when you right-click anywhere else in a row, or with **…** when you hover over it: tag, branch, checkout, cherry-pick, revert, merge, rebase, reset and copy. **Reset** asks whether to keep the changes staged, keep them unstaged or discard them.
- **Compare** two commits: open one, then hold ⌘ (Ctrl on Ubuntu) and click the other.
- **Diffs** open when you click a file. Switch between **Unified** and **Side by side**. Changed characters stand out inside a changed line. Long lines wrap, and unchanged lines collapse into a bar: click it to show them all, or use its arrows to show 20 at a time. The buttons beside the layout turn wrapping and collapsing off. The app remembers these choices.
- **Pull requests** appear as a number on the branch label. Green is open, grey is a draft, purple is merged and red is closed. Click the number to open it on GitHub. **Create Pull Request…** fills in the destination branch from Settings and pushes the branch first if the remote doesn't have it. This uses the [GitHub CLI](https://cli.github.com). Install it and run `gh auth login` once.
- **Settings** (the gear) saves your name and email to the global Git configuration, and the destination branch for new pull requests in the current repository. Without a choice, that is the remote's default branch.

![Commit details open under their row](docs/details.png)

- Staging, committing, stashes and worktrees are left to your editor or Git itself.
- **Conflicts** show an operation banner for merge, rebase, cherry-pick and revert. Edit conflicted files in your editor, stage the resolution, then choose **Continue**. **Abort** asks for confirmation and may discard conflict resolutions.

### Keyboard shortcuts

On Ubuntu, use **Ctrl** for **⌘**, **Shift** for **⇧** and **Enter** for **Return** throughout this guide.

| Keys | Action |
| --- | --- |
| ⌘O / ⌘T / ⌘W | Open a folder, show projects, close a tab |
| ⇧⌘[ / ⇧⌘] | Previous or next project |
| ⌘N | Create a branch |
| ⌘F / ↑ / ↓ | Search every commit, open the previous or next one |
| ⌘R | Refresh the active project |
| ⌘, | Settings |
| ⌘Return | Confirm an open form |
| Esc / ⌘/ | Dismiss or clear a selection, show shortcuts |

## Behavior and limits

DAL-gitgraph uses ordinary Git arguments, literal pathspecs and the existing Git configuration. Git hooks, filters and credential helpers can run, so use trusted repositories. Remote operations use your existing credentials with terminal prompts disabled. Pull requests use the GitHub CLI and its login. There is no built-in login flow, clone wizard, force push, hard reset or conflict editor.

The active repository refreshes locally about every 15 seconds while idle, and its pull requests about every two minutes. DAL-gitgraph checks the repository root and HEAD before applying edits. These checks help detect changes from other clients. Git's own locking and conflict rules still apply. Branch deletion uses `git branch -d`.

The app saves open tabs, recent folders, column widths, the diff view choices and pull request destinations in `~/Library/Application Support/DAL-gitgraph/session.json` on macOS or `~/.config/DAL-gitgraph/session.json` on Ubuntu. The app honors an absolute `XDG_CONFIG_HOME` in place of `~/.config`. If this file does not exist, DAL-gitgraph reopens tabs and recent folders from the previous version. It leaves the earlier session file untouched. Use `--no-session` to skip reading and writing session state. You can repeat `--repo PATH`.

Patch capture is bounded at 4 MiB, with up to 12,000 displayed lines and 280 lines per page. Individual long lines are shortened. Non-UTF-8 paths fail closed. Use Git directly for unusually large output or unsupported paths.

## Build on macOS

Install Apple's command line developer tools and Git. The first build downloads the [pinned compiler archive](https://github.com/anomalyco/blood/releases/tag/v0.0.23), verifies its SHA-256 checksum, extracts it under `.build/toolchain` and fetches the packages pinned in `app/package.lock`. It leaves your shell profile unchanged.

```sh
make mac
make verify
open dist/DAL-gitgraph.app
```

`make mac` runs checks, lint and the native test suite, then builds and ad-hoc signs the release app and makes the Mac ZIP. `make verify` extracts the ZIP, checks the signature and linked libraries, renders every screen, runs a live window test with a real right-click and checks that sample refs and working state are unchanged. This needs a signed-in Mac desktop with Metal. `make test` runs the test suite separately. `make icon` rebuilds the bundled vector-derived icon with Swift and iconutil. `make source` packages the sources, scripts, notices and screenshots.

The only code outside Blood is `app/native`, a small AppKit bridge that passes right-clicks to the UI. The toolkit drops them on macOS. On Ubuntu, click a label or use **…** instead.

The project uses the Blood UI, UI app and desktop packages. Their license and notices ship under `assets/Blood` and in the app bundle.

## Build and verify Ubuntu packages

Use Docker with BuildKit and Make. Select the architecture explicitly when building for another CPU. Cross-architecture builds require Docker support for the requested platform.

```sh
make ubuntu ARCH=amd64
make ubuntu ARCH=arm64
```

The Ubuntu 24.04 build image downloads the matching [Blood compiler](https://github.com/anomalyco/blood/releases/tag/v0.0.23) and [wgpu-native v29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1) and verifies both downloads. The Clang 19 wrapper enables GNU-style inline assembly only for the pinned UI package’s Linux files that declare ELF library dependencies. The package includes its own renderer under `/usr/lib/dal-gitgraph`, with license notices in `/usr/share/doc/dal-gitgraph/copyright`.

The build runs checks, lint and native tests. A second Ubuntu image installs the resulting Debian package, renders eight screens and opens live windows on Xvfb and Weston as an unprivileged user. It verifies the installed files and the renderer path. It also checks that Git state, refs and the saved session are unchanged. The package is exported to `dist/` only after these checks pass. The same installers were also tested on Ubuntu 26.04 LTS.

## Native Windows status

[Blood's UI documentation](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/ui/README.md) classifies its Win32, Direct3D 12 and DirectWrite backend as experimental. The [Windows build guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md) distinguishes compiler support from desktop UI testing.

On the Mac, `make windows-check` successfully generated Windows x64 LLVM IR and compiled all generated modules to AMD64 COFF objects. This verifies the Blood code generation path. The native Windows C modules, SDK link, window, Git for Windows behavior and packaging remain unverified. The Ubuntu installer is the option for WSL 2. This release has no native Windows executable.

The included `scripts/check-windows.ps1` is a separate native build and window smoke test for a Windows machine. It needs Blood 0.0.23, Git, Clang, LLD, Visual Studio C++ Build Tools and the Windows SDK. Run it from PowerShell in an x64 Native Tools environment. It builds a release executable and opens a disposable Git repository.

```powershell
pwsh -File .\scripts\check-windows.ps1
```

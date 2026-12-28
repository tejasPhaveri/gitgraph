# DAL-gitgraph

DAL-gitgraph is a Git graph client in the style of VS Code's Git Graph. It ships as two apps: a standalone native desktop client (macOS, Ubuntu, Windows) and a terminal (TUI) git graph for code on servers and other machines.

![DAL-gitgraph desktop app showing the commit graph and three project tabs](docs/history.png)

![DAL-gitgraph terminal app showing the commit graph with a commit's details open](docs/terminal.png)

## What it does

- Displays the commit graph with multi-select branch and author filters, a remote-branch toggle, and full-history search
- Shows in-place commit details, commit comparisons, and unified or side-by-side diffs with character-level highlights
- Runs branch and commit actions (checkout, branch, tag, merge, rebase, cherry-pick, revert, reset, push, pull, fetch) and shows conflict banners
- Shows GitHub pull request badges on branches and creates pull requests through the GitHub CLI
- Uses your system Git executable directly, with no editor or web runtime required

## Install the desktop app

Download the package for your system from [GitHub Releases](https://github.com/tejasPhaveri/DAL-gitgraph/releases/latest). No GitHub login is needed to download.

### macOS (Apple Silicon, macOS 15+)

Unzip `DAL-gitgraph-macOS-arm64.zip`, move `DAL-gitgraph.app` to Applications, and open it from there. The app uses an ad-hoc signature and is not notarized, so macOS may block the first launch: open **System Settings**, **Privacy & Security**, then choose **Open Anyway**. You can also [build locally](docs/building.md#macos-apple-silicon).

### Ubuntu 24.04 and 26.04 LTS

Download the `amd64` or `arm64` package (`dpkg --print-architecture` prints yours), then run from that folder:

```sh
sudo apt update
sudo apt install "./dal-gitgraph_0.4.1_$(dpkg --print-architecture).deb"
dal-gitgraph
```

### Windows 10 and 11 (experimental)

Run `DAL-gitgraph-Windows-x64-Setup.exe` on a 64-bit x86 PC with [Git for Windows](https://git-scm.com/download/win) installed. It installs for your user with no administrator rights. The setup program is not code-signed, so SmartScreen may warn you: choose **More info**, then **Run anyway**.

## In a terminal on Linux

A single executable for Linux (`amd64` or `arm64`) that needs only Git and the C library, with no display. No GitHub login is needed to download:

```sh
case "$(uname -m)" in aarch64) arch=arm64 ;; *) arch=amd64 ;; esac
mkdir -p ~/.local/bin
curl -fL "https://github.com/tejasPhaveri/DAL-gitgraph/releases/latest/download/dal-gitgraph-tui-linux-$arch" -o ~/.local/bin/dal-gitgraph-tui
chmod +x ~/.local/bin/dal-gitgraph-tui
```

Run `dal-gitgraph-tui` inside a repository (add `~/.local/bin` to `PATH` if needed). Press **?** for keys.

In-app updates and pull request features use the [GitHub CLI](https://cli.github.com) and need `gh auth login`. Installing does not.

## Built with

Both apps are written in [Blood 0.0.23](https://github.com/anomalyco/blood). On Linux the desktop app draws through [wgpu-native](https://github.com/gfx-rs/wgpu-native), a Rust library. A little C and Objective-C in `app/native` connects to the operating system. License notices for Blood and wgpu-native are in `assets/`.

## Documentation

- [Guide](docs/guide.md) — features, shortcuts, updates, limits, and settings locations
- [Building and releasing](docs/building.md) — building, testing, and releasing on macOS, Ubuntu, and Windows

## License

[MIT](LICENSE). Fork it, change it, share it.

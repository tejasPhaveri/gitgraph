# Building and releasing

Both apps are written in [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). Shared logic and the desktop UI live in `app/`; the terminal UI lives in `tui/`.

The only non-Blood app code is in `app/native/`: it forwards right-clicks and enables font smoothing on macOS, opens the folder picker and links on macOS and Windows, and sets the window icon on Windows. On Ubuntu and Windows, commit menus open from a branch label or the row's **…** button; Linux uses Zenity and `xdg-open` directly from `app/desktop.blood`.

Third-party license notices for Blood (`assets/Blood/`) and wgpu-native (`assets/wgpu-native/`) live in [assets/](../assets/) and are bundled into packaged builds.

## macOS (Apple Silicon)

Install Apple's Command Line Tools and Git. The first build downloads the [pinned Blood 0.0.23 archive](https://github.com/anomalyco/blood/releases/tag/v0.0.23), verifies its SHA-256 checksum, extracts it to `.build/toolchain`, and fetches packages pinned in `app/package.lock`. Your shell profile is not modified.

```sh
make mac
make verify
open dist/DAL-gitgraph.app
```

Make targets:

- `make mac` — checks version consistency, fetches packages, runs `check`, `lint`, and native tests, builds and ad-hoc signs `dist/DAL-gitgraph.app`, renders the welcome screen headlessly, and writes `dist/DAL-gitgraph-macOS-arm64.zip`.
- `make verify` — extracts the ZIP, checks the signature, `arm64` architecture, and linked libraries, renders all screens, runs a live window test with a real right-click, and verifies that sample repository status and refs are unchanged. Needs a signed-in Mac desktop with Metal.
- `make test` — fetches packages and runs `check`, `lint`, and the native test suite.
- `make run` — runs the desktop app directly (`./scripts/blood run`).
- `make icon` — rebuilds `assets/DAL-gitgraph.icns` and `assets/DAL-gitgraph.png` using Swift and `iconutil`.
- `make source` — writes `dist/DAL-gitgraph-source.zip`.

## Ubuntu (desktop package and Linux terminal app)

Requires Docker with BuildKit and Make. Specify `ARCH` explicitly for cross-architecture builds (requires Docker emulation support for the target CPU; increase the per-launch timeout with e.g. `LIMIT=1200` under emulation).

```sh
make ubuntu ARCH=amd64
make ubuntu ARCH=arm64
```

`scripts/ubuntu.Dockerfile` runs three stages:

1. **Build (`ubuntu:24.04`)**: downloads and verifies Blood 0.0.23 and [wgpu-native v29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1). `scripts/linux-cc.sh` wraps Clang 19 to enable `-fgnu-inline-asm` only for the pinned UI package's Linux files that declare ELF `.deplibs` dependencies. Runs checks, lint, and native tests for both apps, bundles `libwgpu_native.so` under `/usr/lib/dal-gitgraph` with notices in `/usr/share/doc/dal-gitgraph/copyright`, and verifies the terminal binary links only standard C/GCC libraries.
2. **Verify desktop (`ubuntu:24.04`)**: installs the `.deb`, verifies installed files and the renderer path, renders eight screens, runs live windows on Xvfb (X11) and Weston (Wayland) as an unprivileged user, and checks that Git state, refs, and session files are unchanged. The resulting `.deb` installers were also tested on Ubuntu 26.04 LTS.
3. **Verify terminal (`ubuntu:24.04` with only `git`, no desktop libraries)**: renders terminal screens and runs a live pseudo-terminal check without changing the repository or session.

Only after all checks pass are `dal-gitgraph_<version>_<arch>.deb` and `dal-gitgraph-tui-linux-<arch>` exported to `dist/`.

## Terminal app (local development)

```sh
make tui
make tui-test
```

`make tui` builds `.build/tui-dev` for the computer you are on (macOS or Linux) and runs it. `make tui-test` runs checks, lint, and native tests. `scripts/tui.sh` copies `tui/*.blood` and the shared non-UI files from `app/` into `.build/tui` before running the compiler; always edit the originals in `app/` and `tui/`.

## Windows (experimental)

Blood's [Windows support](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md) and its Direct3D 12 window backend are experimental. Install Git, PowerShell 7, Clang 16 or newer with `lld-link`, Visual Studio C++ Build Tools with a Windows SDK, and [Inno Setup 6](https://jrsoftware.org/isinfo.php). From an x64 Native Tools prompt, run:

```powershell
pwsh -File .\scripts\build-windows.ps1
```

The script downloads and verifies Blood 0.0.23, runs fetch, check, lint, release build, and native tests, runs a live window smoke test on a temporary repository, and writes `DAL-gitgraph-Windows-x64.exe` and `DAL-gitgraph-Windows-x64-Setup.exe` to `dist/`.

On macOS, `make windows-check` compiles the Blood modules to `x86_64-pc-windows-msvc` COFF object files. Native C compilation, linking, and Windows runtime require a Windows build.

## Releasing

GitHub Actions ([.github/workflows/release.yml](../.github/workflows/release.yml)) builds, tests, signs, and publishes every release:

1. In a pull request, set the version with `scripts/version.sh 1.2.3` (updates `app/version.blood`, `app/package.blood`, `tui/package.blood`, `assets/Info.plist`, and `README.md`) and write release notes in `docs/releases/1.2.3.md`.
2. Merge to `main`. The workflow builds and tests on macOS, Windows, and both Linux architectures, then waits.
3. The release owner opens the run and chooses **Review deployments**, `release`, **Approve and deploy**. The workflow signs `update.json`, tests updating a `0.0.1` build to the new packages on every system, and publishes the release. Installed apps offer the update within an hour.

Pull requests run the same builds and tests and test updating a `0.0.1` build to the currently published release; they do not have access to the signing key.

Installed apps trust one Ed25519 signing key (`UPDATE_KEY` in `app/version.blood`). The private key is stored in the `UPDATE_SIGNING_KEY` secret of the `release` environment, which is available only on `main` after the release owner approves. The release owner keeps a backup copy because GitHub cannot display a secret again. Never commit the key; if it is lost, installed apps cannot update themselves and must be reinstalled manually.

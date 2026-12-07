# Path to Finder

[English](README.md) · [한국어](README.ko.md)

Paste a path to open a folder or select a file in macOS Finder.

## Build and launch

The app targets macOS 14 or later.

If Command Line Tools are missing, run `xcode-select --install`. Check the selected toolchain with `xcode-select -p` and `swift --version`. From the repository root, run:

```sh
swift build
./scripts/test.sh
./scripts/build-app.sh
open '.build/Path to Finder.app'
```

The test script supplies the selected Command Line Tools' Swift Testing paths when needed. `build-app.sh` builds a release executable and creates an ad hoc-signed app bundle for local use in `.build`.

## Verification

The public source at [commit `7e0ba05`](https://github.com/youdozi/path-to-finder/commit/7e0ba05c99bdd676f94f8a5bb705360934b0aa5b) built successfully using the steps above on macOS 26.3.1 (Apple Silicon, arm64) with Apple's Command Line Tools and Swift 6.3. All 7 automated path resolution tests passed.

Five manual GUI checks passed on the same Mac.

- Opened a folder in Finder using an absolute path.
- Opened a folder in Finder using a path relative to the project root.
- Opened a folder in Finder using a path relative to the current Finder window.
- Selected a file with spaces in its name in Finder.
- Opened the path window with Control–Option–Command–P while another app was in front.

Intel Macs and other macOS versions were not tested.

## Use

- Open the path window from the Dock, the folder icon in the menu bar, or **Window → Show Path Window** (⌘L). Use ⌃⌥⌘P from other apps when the shortcut registers. The folder menu shows whether it is available.
- Paste with ⌘V. Enter an absolute path such as `/Users/shared notes.txt`, a home path such as `~/Documents`, or a relative path such as `./src` or `../notes.txt`. Type spaces directly.
- For relative paths, choose **Project Root** and pick a folder, or choose **Finder Window**. The app remembers the project folder on this Mac. Use **Refresh Finder Folder** to update the preview after changing Finder windows. The app rechecks the Finder folder before acting on a relative path.
- Check the base and resolved path, then press Return or click the Finder button.

macOS may ask for Automation access when you use **Finder Window**. You can manage that access in **System Settings → Privacy & Security → Automation**. Absolute, home, and project-relative paths work independently of that setting. The app reads paths locally and uses ordinary system paste.

MIT License © 2026 youdozi.

# Path to Finder

Paste a path to open a folder or select a file in macOS Finder.

## Build and launch

The app targets macOS 14 or later. The steps below were verified on Apple Silicon with macOS 26.3.1 and Apple's Command Line Tools with Swift 6.3.

If Command Line Tools are missing, run `xcode-select --install`. Check the selected toolchain with `xcode-select -p` and `swift --version`. From the repository root, run:

```sh
swift build
./scripts/test.sh
./scripts/build-app.sh
open '.build/Path to Finder.app'
```

The test script supplies the selected Command Line Tools' Swift Testing paths when needed. `build-app.sh` builds a release executable and creates an ad hoc-signed app bundle for local use in `.build`.

## Use

- Open the path window from the Dock, the folder icon in the menu bar, or **Window → Show Path Window** (⌘L). Use ⌃⌥⌘P from other apps when the shortcut registers. The folder menu shows whether it is available.
- Paste with ⌘V. Enter an absolute path such as `/Users/shared notes.txt`, a home path such as `~/Documents`, or a relative path such as `./src` or `../notes.txt`. Type spaces directly.
- For relative paths, choose **Project Root** and pick a folder, or choose **Finder Window**. The app remembers the project folder on this Mac. Use **Refresh Finder Folder** to update the preview after changing Finder windows. The app rechecks the Finder folder before acting on a relative path.
- Check the base and resolved path, then press Return or click the Finder button.

macOS may ask for Automation access when you use **Finder Window**. You can manage that access in **System Settings → Privacy & Security → Automation**. Absolute, home, and project-relative paths work independently of that setting. The app reads paths locally and uses ordinary system paste.

MIT License © 2026 youdozi.

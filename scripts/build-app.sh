#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
swift build --configuration release
bin_dir=$(swift build --configuration release --show-bin-path)
app="$PWD/.build/Path to Finder.app"

mkdir -p "$app/Contents/MacOS"
install -m 644 scripts/Info.plist "$app/Contents/Info.plist"
install -m 755 "$bin_dir/PathToFinder" "$app/Contents/MacOS/PathToFinder"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
printf '\n%s\n' "$app"

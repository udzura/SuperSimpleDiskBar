#!/bin/sh
set -eu
cd "$(dirname "$0")"

swift build -c release
bin_dir=$(swift build -c release --show-bin-path)
app=dist/SuperSimpleDiskBar.app
mkdir -p "$app/Contents/MacOS"
cp "$bin_dir/DiskBar" "$app/Contents/MacOS/DiskBar"
cp Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"

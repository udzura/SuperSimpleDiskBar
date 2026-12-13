#!/bin/sh
set -eu
cd "$(dirname "$0")"

swift build -c release
bin_dir=$(swift build -c release --show-bin-path)
app=dist/SuperSimpleDiskBar.app
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"
install -m 755 "$bin_dir/DiskBar" "$app/Contents/MacOS/"
install -m 644 Info.plist "$app/Contents/"

install -m 644 Resources/SuperSimpleDiskBar.icns "$resources/"

for locale in Resources/*.lproj; do
    mkdir -p "$app/Contents/$locale"
    install -m 644 "$locale"/*.strings "$app/Contents/$locale/"
done
codesign --force --sign - "$app"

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

xcode_major=$(xcodebuild -version 2>/dev/null | awk '/^Xcode / {print int($2)}')
if [ "${xcode_major:-0}" -ge 26 ]; then
    icon=$(plutil -extract CFBundleIconName raw Info.plist)
    xcrun actool "Resources/$icon.icon" --compile "$resources" \
        --app-icon "$icon" --platform macosx --target-device mac \
        --minimum-deployment-target "$(plutil -extract LSMinimumSystemVersion raw Info.plist)" \
        --standalone-icon-behavior all --output-partial-info-plist .build/icon-info.plist \
        --output-format human-readable-text --warnings --errors
else
    echo "Xcode 26 or later unavailable. Using the legacy .icns icon." >&2
    plutil -remove CFBundleIconName "$app/Contents/Info.plist"
    rm -f "$resources/Assets.car"
    install -m 644 Resources/SuperSimpleDiskBar.icns "$resources/"
fi

for locale in Resources/*.lproj; do
    mkdir -p "$app/Contents/$locale"
    install -m 644 "$locale"/*.strings "$app/Contents/$locale/"
done
codesign --force --sign - "$app"

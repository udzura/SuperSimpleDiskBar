# SuperSimpleDiskBar

**English** · [日本語](README.ja.md)

SuperSimpleDiskBar shows disk usage on one line in the macOS menu bar. By default, it shows free space and the percentage in use.

`174Gi free · 60% used`

<img src="docs/images/menu-bar.png" width="551" alt="SuperSimpleDiskBar showing 60% disk usage in the menu bar, with GiB selected in the Display Units submenu">

It monitors the startup disk’s data volume (`/System/Volumes/Data`) by default. It refreshes at launch, every 60 seconds, whenever you change the volume or units, and each time you open the menu.

The text and progress bar turn **yellow** at 20% free and **red** at 10% free or less. In Light Mode, the yellow is a darker amber (`#8A6500`) for better contrast. The standard color returns above 20% free. These thresholds use the percentage reported by `df` (80% and 90% used).

## Build and run

You’ll need macOS 13 or later and Swift 6.0 or later. The app uses AppKit and Swift Package Manager with no third-party dependencies.

Run these commands from the project directory.

```sh
swift test
./build-app.sh
open dist/SuperSimpleDiskBar.app
```

You can run the app directly from `dist` without installing it. With `LSUIElement` enabled, the app runs in the menu bar without a Dock icon.

## Using the menu

Click the readout to see free space, total capacity, and the percentage used below the app name and version. The menu shows the last reading immediately and refreshes it in the background.

| Menu item | Action |
| --- | --- |
| **Select Volume** | Choose the startup disk or another mounted volume. Hidden volumes are omitted. |
| **Display Units** | Switch between GiB (base 1024, the default) and GB (base 1000). |
| **Display Style** | Choose free space or a disk icon, paired with a usage percentage or a progress bar. The bar fills from the left and shows the percentage in the center. |
| **Open Storage Settings** | Open **System Settings → General → Storage**. |
| **Open at Login** | Turn automatic launch at login on or off. It’s off by default. |
| **Quit** | Quit SuperSimpleDiskBar. |

The app remembers your selected mount point, units, and display style across launches.

The **Open at Login** checkmark reflects the current macOS setting each time you open the menu. If macOS requires approval, choose **Open Login Items** in the dialog and allow SuperSimpleDiskBar to open at login.

The menu and readout follow your preferred languages in macOS. The app supports English, Japanese, Spanish, Korean, Simplified Chinese, and Traditional Chinese. If none of your preferred languages are supported, it uses English.

## How disk usage is measured

SuperSimpleDiskBar runs `/bin/df -h` for GiB or `/bin/df -H` for GB. It passes the absolute mount path as a single argument without invoking a shell. The menu shows `Avail` (free space), `Size` (total capacity), and `Capacity` (percentage used) exactly as reported, including unit suffixes such as `174Gi` or `187G`.

If the disk is disconnected or the reading fails, the app shows `Disk —` and tries again at the next refresh.

## App bundle and icon

[build-app.sh](build-app.sh) runs `swift build -c release` and packages the executable, `Info.plist`, the icon, and the translations from `Resources/*.lproj/Localizable.strings` into `dist/SuperSimpleDiskBar.app`. It applies an ad hoc signature for local use.

To use the icon style introduced in macOS 26, select Xcode 26 or later before building. The script uses `actool` to compile `Resources/SuperSimpleDiskBar.icon` into `Assets.car` and a compatible `.icns` file. With an older version of Xcode or only the Command Line Tools installed, the script uses `Resources/SuperSimpleDiskBar.icns` instead.

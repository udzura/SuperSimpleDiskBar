import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

withExtendedLifetime(DiskBar()) {
    app.run()
}

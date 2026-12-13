import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
let unavailable = "Disk —"
item.button?.title = unavailable

let menu = NSMenu()
menu.addItem(withTitle: "終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    .target = app
item.menu = menu

let queue = DispatchQueue(label: "DiskBar.df", qos: .utility)
let timer = DispatchSource.makeTimerSource(queue: queue)
timer.schedule(deadline: .now(), repeating: .seconds(60))
timer.setEventHandler { @Sendable in
    let title = DiskUsage.readTitle() ?? unavailable
    DispatchQueue.main.async {
        item.button?.title = title
    }
}
timer.activate()
app.run()

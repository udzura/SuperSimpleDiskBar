import AppKit

@MainActor
final class DiskBar: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let volumeKey = "volumePath"
    private let unitKey = "displayUnit"
    private var volume = DiskUsage.defaultVolume
    private var unit = DisplayUnit.binary
    private var timer: DispatchSourceTimer?

    override init() {
        super.init()
        if let saved = UserDefaults.standard.string(forKey: volumeKey),
           DiskUsage.isValidVolumePath(saved) {
            volume = saved
        }
        if let saved = UserDefaults.standard.string(forKey: unitKey),
           let savedUnit = DisplayUnit(rawValue: saved) {
            unit = savedUnit
        }

        let menu = NSMenu()
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
           let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            menu.addItem(withTitle: "\(name) v\(version)", action: nil, keyEquivalent: "").isEnabled = false
            menu.addItem(.separator())
        }

        let targets = NSMenu(title: "対象設定")
        targets.delegate = self
        menu.addItem(withTitle: targets.title, action: nil, keyEquivalent: "").submenu = targets

        let units = NSMenu(title: "表示単位")
        for choice in DisplayUnit.allCases {
            let option = units.addItem(withTitle: choice.rawValue, action: #selector(selectUnit(_:)), keyEquivalent: "")
            option.target = self
            option.representedObject = choice
            option.state = choice == unit ? .on : .off
        }
        menu.addItem(withTitle: units.title, action: nil, keyEquivalent: "").submenu = units

        menu.addItem(withTitle: "ストレージ設定を開く", action: #selector(openStorage), keyEquivalent: "")
            .target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            .target = NSApp
        item.menu = menu
        startMonitoring()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let mounted = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil, options: .skipHiddenVolumes
        ) ?? []
        let paths = mounted.map(\.path).filter {
            $0 != "/" && $0 != DiskUsage.defaultVolume && DiskUsage.isValidVolumePath($0)
        }.sorted()
        for path in [DiskUsage.defaultVolume] + paths {
            let title = path == DiskUsage.defaultVolume ? "起動ディスク（デフォルト）" : path
            let option = menu.addItem(withTitle: title, action: #selector(selectVolume(_:)), keyEquivalent: "")
            option.target = self
            option.toolTip = path
            option.representedObject = path
            option.state = path == volume ? .on : .off
        }
        if volume != DiskUsage.defaultVolume && !paths.contains(volume) {
            menu.addItem(withTitle: "\(volume)（未接続）", action: nil, keyEquivalent: "").state = .on
        } else if paths.isEmpty {
            menu.addItem(withTitle: "ほかのディスクはありません", action: nil, keyEquivalent: "")
        }
    }

    @objc private func selectVolume(_ sender: NSMenuItem) {
        guard let path = sender.representedObject as? String, path != volume else { return }
        volume = path
        UserDefaults.standard.set(path, forKey: volumeKey)
        startMonitoring()
    }

    @objc private func selectUnit(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? DisplayUnit, choice != unit else { return }
        unit = choice
        UserDefaults.standard.set(choice.rawValue, forKey: unitKey)
        sender.menu?.items.forEach { $0.state = $0 === sender ? .on : .off }
        startMonitoring()
    }

    private func startMonitoring() {
        timer?.cancel()
        item.button?.title = "Disk —"
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        timer.schedule(deadline: .now(), repeating: .seconds(60))
        timer.setEventHandler { @Sendable [weak self, volume, unit] in
            let title = DiskUsage.readTitle(for: volume, unit: unit) ?? "Disk —"
            DispatchQueue.main.async { [weak self] in
                guard let self, self.volume == volume, self.unit == unit else { return }
                self.item.button?.title = title
            }
        }
        self.timer = timer
        timer.activate()
    }

    @objc private func openStorage() {
        let url = URL(string: "x-apple.systempreferences:com.apple.settings.Storage")!
        NSWorkspace.shared.open(url)
    }
}

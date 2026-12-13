import AppKit
import ServiceManagement

enum DisplayStyle: String, CaseIterable {
    case text, progressBar
}

@MainActor
final class DiskBar: NSObject, NSMenuDelegate, NSMenuItemValidation {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let strings = DiskBarStrings(bundle: .main)
    private let loginItem = SMAppService.mainApp
    private let volumeKey = "volumePath"
    private let unitKey = "displayUnit"
    private let styleKey = "displayStyle"
    private var volume = DiskUsage.defaultVolume
    private var unit = DisplayUnit.binary
    private var style = DisplayStyle.text
    private var latestUsage: DiskUsage?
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
        if let saved = UserDefaults.standard.string(forKey: styleKey),
           let savedStyle = DisplayStyle(rawValue: saved) {
            style = savedStyle
        }

        let menu = NSMenu()
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
           let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            menu.addItem(withTitle: "\(name) v\(version)", action: nil, keyEquivalent: "").isEnabled = false
            menu.addItem(.separator())
        }

        let targets = NSMenu(title: strings.selectVolume)
        targets.delegate = self
        menu.addItem(withTitle: targets.title, action: nil, keyEquivalent: "").submenu = targets

        addOptions(to: menu, title: strings.displayUnits, selected: unit,
                   action: #selector(selectUnit(_:)), label: \.rawValue)
        addOptions(to: menu, title: strings.displayStyle, selected: style,
                   action: #selector(selectStyle(_:)), label: strings.styleName)

        menu.addItem(withTitle: strings.openStorage, action: #selector(openStorage), keyEquivalent: "")
            .target = self
        menu.addItem(withTitle: strings.openAtLogin, action: #selector(toggleOpenAtLogin), keyEquivalent: "")
            .target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: strings.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            .target = NSApp
        item.menu = menu
        startMonitoring()
    }

    private func addOptions<Choice: CaseIterable & Equatable>(
        to menu: NSMenu, title: String, selected: Choice, action: Selector, label: (Choice) -> String
    ) {
        let submenu = NSMenu(title: title)
        for choice in Choice.allCases {
            let option = submenu.addItem(withTitle: label(choice), action: action, keyEquivalent: "")
            option.target = self
            option.representedObject = choice
            option.state = choice == selected ? .on : .off
        }
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleOpenAtLogin) {
            menuItem.state = loginItem.opensAtLogin ? .on : .off
        }
        return true
    }

    @objc private func toggleOpenAtLogin() {
        let message: String
        switch loginItem.toggleOpenAtLogin() {
        case .updated: return
        case .requiresApproval: message = strings.loginApprovalRequired
        case .failed: message = strings.loginChangeFailed
        }

        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: strings.openLoginItems)
        alert.addButton(withTitle: strings.cancel)
        if alert.runModal() == .alertFirstButtonReturn {
            SMAppService.openSystemSettingsLoginItems()
        }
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
            let title = path == DiskUsage.defaultVolume ? strings.startupDisk : path
            let option = menu.addItem(withTitle: title, action: #selector(selectVolume(_:)), keyEquivalent: "")
            option.target = self
            option.toolTip = path
            option.representedObject = path
            option.state = path == volume ? .on : .off
        }
        if volume != DiskUsage.defaultVolume && !paths.contains(volume) {
            menu.addItem(withTitle: strings.disconnected(volume), action: nil, keyEquivalent: "").state = .on
        } else if paths.isEmpty {
            menu.addItem(withTitle: strings.noOtherVolumes, action: nil, keyEquivalent: "")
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

    @objc private func selectStyle(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? DisplayStyle, choice != style else { return }
        style = choice
        UserDefaults.standard.set(choice.rawValue, forKey: styleKey)
        sender.menu?.items.forEach { $0.state = $0 === sender ? .on : .off }
        updateStatus(latestUsage)
    }

    static let lowSpaceColor = NSColor(name: nil) { appearance in
        guard appearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua else {
            return .systemYellow
        }
        return NSColor(srgbRed: 0x8A / 255.0, green: 0x65 / 255.0, blue: 0, alpha: 1)
    }

    private func updateStatus(_ usage: DiskUsage?) {
        latestUsage = usage
        guard let button = item.button else { return }
        let summary = strings.status(usage)
        let color: NSColor? = switch usage?.spaceLevel {
        case .critical: .systemRed
        case .low: Self.lowSpaceColor
        case .normal, nil: nil
        }

        let title: String
        if style == .progressBar, let usage, let percent = usage.usedPercent {
            title = strings.freeSpace(usage.available)
            button.image = Self.usageBar(percent: percent, label: usage.capacity, color: color)
            button.imagePosition = .imageTrailing
            button.toolTip = summary
        } else {
            title = summary
            button.image = nil
            button.imagePosition = .noImage
            button.toolTip = nil
        }
        if let color {
            button.attributedTitle = NSAttributedString(string: title, attributes: [.foregroundColor: color])
        } else {
            button.title = title
        }
        button.setAccessibilityLabel(summary)
    }

    private func startMonitoring() {
        timer?.cancel()
        updateStatus(nil)
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        timer.schedule(deadline: .now(), repeating: .seconds(60))
        timer.setEventHandler { @Sendable [weak self, volume, unit] in
            let usage = DiskUsage.read(for: volume, unit: unit)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.volume == volume, self.unit == unit else { return }
                self.updateStatus(usage)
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

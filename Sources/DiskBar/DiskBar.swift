import AppKit
import ServiceManagement

enum DisplayStyle: String, CaseIterable {
    case text, iconPercentage, progressBar, iconProgressBar
}

@MainActor
final class DiskBar: NSObject, NSMenuDelegate, NSMenuItemValidation {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let summaryItem = NSMenuItem()
    private let strings = DiskBarStrings(bundle: .main)
    private let loginItem = SMAppService.mainApp
    private let volumeKey = "volumePath"
    private let unitKey = "displayUnit"
    private let styleKey = "displayStyle"
    private var volume = DiskUsage.defaultVolume
    private var unit = DisplayUnit.binary
    private var style = DisplayStyle.text
    private var latestUsage: DiskUsage?
    private let timer = DispatchSource.makeTimerSource(queue: .main)
    private var readTask: Task<Void, Never>?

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
        menu.delegate = self
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String,
           let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            menu.addItem(withTitle: "\(name) v\(version)", action: nil, keyEquivalent: "").isEnabled = false
        }
        summaryItem.isEnabled = false
        menu.addItem(summaryItem)
        menu.addItem(.separator())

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
        timer.setEventHandler { [weak self] in self?.refreshUsage() }
        timer.schedule(deadline: .now() + .seconds(60), repeating: .seconds(60))
        timer.activate()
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

    func menuWillOpen(_ menu: NSMenu) {
        if menu === item.menu { refreshUsage() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu !== item.menu else { return }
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
        summaryItem.title = strings.menuSummary(usage)
        guard let button = item.button else { return }
        let summary = strings.status(usage)
        let color: NSColor? = switch usage?.spaceLevel {
        case .critical: .systemRed
        case .low: Self.lowSpaceColor
        case .normal, nil: nil
        }

        var title = summary
        var image: NSImage?
        var position = NSControl.ImagePosition.noImage
        if let usage, let percent = usage.usedPercent {
            switch style {
            case .text:
                break
            case .iconPercentage:
                title = strings.percentageUsed(usage.capacity)
                image = Self.diskIcon(color: color)
                position = .imageLeading
            case .progressBar, .iconProgressBar:
                let withIcon = style == .iconProgressBar
                title = withIcon ? "" : strings.freeSpace(usage.available)
                image = Self.usageBar(percent: percent, label: usage.capacity, color: color, withIcon: withIcon)
                position = withIcon ? .imageOnly : .imageTrailing
            }
        }
        // Setting a title can change AppKit's image and its position.
        if let color, !title.isEmpty {
            button.attributedTitle = NSAttributedString(string: title, attributes: [.foregroundColor: color])
        } else {
            button.title = title
        }
        button.image = image
        button.imagePosition = position
        button.toolTip = image == nil ? nil : summary
        button.setAccessibilityLabel(summary)
    }

    private func startMonitoring() {
        readTask?.cancel()
        readTask = nil
        updateStatus(nil)
        refreshUsage()
    }

    private func refreshUsage() {
        guard readTask == nil else { return }
        readTask = Task { [weak self, volume, unit] in
            let usage = await Task.detached(priority: .utility) {
                DiskUsage.read(for: volume, unit: unit)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.readTask = nil
            self.updateStatus(usage)
        }
    }

    @objc private func openStorage() {
        let url = URL(string: "x-apple.systempreferences:com.apple.settings.Storage")!
        NSWorkspace.shared.open(url)
    }
}
